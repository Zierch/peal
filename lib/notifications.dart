import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'model.dart';

/// Notification ids. Android only has a 32-bit int, so the ranges are fixed:
///
/// * `< id * 10 + 7` — the repeating schedule, one slot per weekday
/// * `500000000 + id * 100 + n` — interval occurrences
/// * `900000000 + id` — the one snoozed notification
const int _intervalBase = 500000000;
const int _snoozeBase = 900000000;
const int _testId = 999999999;

const int _intervalMax = 24;

const String _vibrateChannel = 'peal_reminders';
const String _quietChannel = 'peal_reminders_quiet';

const String _actionSnooze = 'snooze';
const String _actionDone = 'done';

int slotId(int reminderId, int slot) => reminderId * 10 + slot;
int intervalId(int reminderId, int index) => _intervalBase + reminderId * 100 + index;
int snoozeId(int reminderId) => _snoozeBase + reminderId;

class Notifier {
  Notifier._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static Future<Notifier> init() async {
    tz_data.initializeTimeZones();
    await _useDeviceTimeZone();

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    await _createChannels(plugin);
    return Notifier._(plugin);
  }

  /// Android 13 asks for notifications at startup. Exact alarms are a separate
  /// grant that throws the user into system Settings, so it is only asked for
  /// from the battery guide, never on launch.
  Future<void> requestNotificationsPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  /// Opens the system "Alarms & reminders" screen. Returns whether the grant is
  /// there afterwards.
  Future<bool> requestExactAlarms() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestExactAlarmsPermission();
    return await canScheduleExact();
  }

  Future<bool> canScheduleExact() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() ?? true;
  }

  /// Cancels everything a reminder owns and reschedules it. Called with the
  /// whole table (disabled rows included) so a reminder that was just turned off
  /// loses its alarms.
  Future<void> sync(List<Reminder> reminders) async {
    for (final reminder in reminders) {
      final id = reminder.id;
      if (id == null) continue;
      await _cancelFor(id);
    }
    for (final reminder in reminders.where((r) => r.enabled)) {
      await _schedule(reminder);
    }
  }

  Future<void> forget(int reminderId) => _cancelFor(reminderId);

  /// A notification five seconds out, so the battery guide can prove the setup
  /// actually works before someone trusts it with a real reminder.
  Future<bool> test() async {
    final scheduled = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    return _scheduleOne(
      id: _testId,
      title: 'Peal works',
      body: 'Alarms will arrive like this one.',
      when: scheduled,
      vibrate: true,
    );
  }

  // ---- internals ---------------------------------------------------------

  Future<void> _cancelFor(int reminderId) async {
    final ids = <int>[
      for (var slot = 0; slot <= 7; slot++) slotId(reminderId, slot),
      for (var i = 0; i < _intervalMax; i++) intervalId(reminderId, i),
      snoozeId(reminderId),
    ];
    await Future.wait(ids.map((id) => _plugin.cancel(id: id)));
  }

  Future<void> _schedule(Reminder reminder) async {
    final id = reminder.id;
    if (id == null) return;
    final payload = jsonEncode({
      'id': id,
      'snooze': reminder.snoozeMinutes,
      'vibrate': reminder.vibrate,
    });
    final body = (reminder.note?.isNotEmpty ?? false)
        ? reminder.note!
        : _repeatText(reminder);

    switch (reminder.repeatRule) {
      case RepeatRule.once:
        await _scheduleOne(
          id: slotId(id, 0),
          title: reminder.title,
          body: body,
          when: _nextTime(reminder.hour, reminder.minute),
          vibrate: reminder.vibrate,
          payload: payload,
        );
      case RepeatRule.daily:
        await _scheduleOne(
          id: slotId(id, 0),
          title: reminder.title,
          body: body,
          when: _nextTime(reminder.hour, reminder.minute),
          vibrate: reminder.vibrate,
          payload: payload,
          match: DateTimeComponents.time,
        );
      case RepeatRule.weekly:
        final days = reminder.weekdays.toList()..sort();
        for (final day in days) {
          await _scheduleOne(
            id: slotId(id, day),
            title: reminder.title,
            body: body,
            when: _nextWeekday(day, reminder.hour, reminder.minute),
            vibrate: reminder.vibrate,
            payload: payload,
            match: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      case RepeatRule.interval:
        final minutes = reminder.intervalMinutes;
        if (minutes == null || minutes <= 0) return;
        final start = tz.TZDateTime.now(tz.local);
        for (var i = 0; i < _intervalMax; i++) {
          await _scheduleOne(
            id: intervalId(id, i),
            title: reminder.title,
            body: body,
            when: start.add(Duration(minutes: minutes * (i + 1))),
            vibrate: reminder.vibrate,
            payload: payload,
          );
        }
    }
  }

  Future<bool> _scheduleOne({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime when,
    required bool vibrate,
    String? payload,
    DateTimeComponents? match,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        vibrate ? _vibrateChannel : _quietChannel,
        vibrate ? 'Reminders' : 'Reminders (silent)',
        channelDescription: vibrate
            ? 'Alarms with sound and vibration'
            : 'Alarms with sound only',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        enableVibration: vibrate,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(_actionSnooze, 'Snooze'),
          AndroidNotificationAction(_actionDone, 'Done',
              cancelNotification: true),
        ],
      ),
    );

    for (final mode in const [
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ]) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: mode,
          matchDateTimeComponents: match,
          payload: payload,
        );
        return true;
      } on PlatformException {
        // Exact alarms were not granted; the second pass is always allowed.
      }
    }
    return false;
  }

  static Future<void> _useDeviceTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep UTC rather than crash; times would be off by the offset.
    }
  }

  static Future<void> _createChannels(
      FlutterLocalNotificationsPlugin plugin) async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      _vibrateChannel,
      'Reminders',
      description: 'Alarms with sound and vibration',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      _quietChannel,
      'Reminders (silent)',
      description: 'Alarms with sound only',
      importance: Importance.max,
      playSound: true,
      enableVibration: false,
    ));
  }

  static tz.TZDateTime _nextTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }
    return next;
  }

  static tz.TZDateTime _nextWeekday(int isoWeekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    final delta = (isoWeekday - now.weekday) % 7;
    var next = tz.TZDateTime(
        tz.local, now.year, now.month, now.day + delta, hour, minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 7));
    }
    return next;
  }

  static String _repeatText(Reminder reminder) {
    switch (reminder.repeatRule) {
      case RepeatRule.once:
        return 'One time';
      case RepeatRule.daily:
        return 'Every day';
      case RepeatRule.weekly:
        return 'Weekly';
      case RepeatRule.interval:
        return 'Every ${reminder.intervalMinutes} min';
    }
  }
}

/// Runs in the app when it is alive.
@pragma('vm:entry-point')
void onNotificationResponse(NotificationResponse response) {
  if (response.actionId == _actionSnooze) {
    notificationTapBackground(response);
  }
}

/// Runs in a background isolate when the app is not running. It does not touch
/// the database: everything it needs travels in the payload, and the snooze is
/// computed in UTC so it does not depend on the timezone being initialised here.
@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  if (response.actionId != _actionSnooze) return;
  final payload = response.payload;
  if (payload == null) return;

  final Map<String, dynamic> data;
  try {
    data = jsonDecode(payload) as Map<String, dynamic>;
  } catch (_) {
    return;
  }
  final id = data['id'] as int?;
  final minutes = data['snooze'] as int? ?? 10;
  final vibrate = data['vibrate'] as bool? ?? true;
  if (id == null) return;

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  await plugin.zonedSchedule(
    id: snoozeId(id),
    title: 'Snoozed reminder',
    body: 'Snoozed for $minutes minutes.',
    scheduledDate:
        tz.TZDateTime.now(tz.UTC).add(Duration(minutes: minutes)),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        vibrate ? _vibrateChannel : _quietChannel,
        vibrate ? 'Reminders' : 'Reminders (silent)',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: vibrate,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(_actionSnooze, 'Snooze'),
          AndroidNotificationAction(_actionDone, 'Done',
              cancelNotification: true),
        ],
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    payload: payload,
  );
}