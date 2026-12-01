/// A reminder and the shape it takes in SQLite.
///
/// Time is stored as hour + minute (not a timestamp) because a reminder is a
/// wall-clock rule, not an instant. The date part comes from the repeat rule.
enum RepeatRule { once, daily, weekly, interval }

class Reminder {
  const Reminder({
    this.id,
    required this.title,
    this.note,
    required this.hour,
    required this.minute,
    this.repeatRule = RepeatRule.once,
    this.repeatArg,
    this.sound,
    this.vibrate = true,
    this.snoozeMinutes = 10,
    this.enabled = true,
    this.createdAt = 0,
  });

  final int? id;
  final String title;
  final String? note;
  final int hour;
  final int minute;
  final RepeatRule repeatRule;

  /// `weekly`: comma separated ISO weekdays, `1` = Monday.
  /// `interval`: minutes between repeats. Null for `once` and `daily`.
  final String? repeatArg;

  /// Android raw resource name, null for the system default sound.
  final String? sound;

  /// Vibrate with this reminder. Per reminder, like [sound].
  final bool vibrate;

  /// Minutes added when the notification's snooze action is used.
  final int snoozeMinutes;
  final bool enabled;
  final int createdAt;

  /// ISO weekdays for a weekly reminder, empty for every other rule.
  Set<int> get weekdays {
    if (repeatRule != RepeatRule.weekly || repeatArg == null) return {};
    return repeatArg!
        .split(',')
        .map((part) => int.tryParse(part.trim()))
        .whereType<int>()
        .where((day) => day >= 1 && day <= 7)
        .toSet();
  }

  /// Minutes between repeats, null unless the rule is `interval`.
  int? get intervalMinutes =>
      repeatRule == RepeatRule.interval ? int.tryParse(repeatArg ?? '') : null;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'note': note,
        'hour': hour,
        'minute': minute,
        'repeat_rule': repeatRule.name,
        'repeat_arg': repeatArg,
        'sound': sound,
        'vibrate': vibrate ? 1 : 0,
        'snooze_minutes': snoozeMinutes,
        'enabled': enabled ? 1 : 0,
        'created_at': createdAt,
      };

  factory Reminder.fromMap(Map<String, Object?> map) => Reminder(
        id: map['id'] as int?,
        title: map['title'] as String,
        note: map['note'] as String?,
        hour: map['hour'] as int,
        minute: map['minute'] as int,
        repeatRule: RepeatRule.values.firstWhere(
          (rule) => rule.name == map['repeat_rule'],
          orElse: () => RepeatRule.once,
        ),
        repeatArg: map['repeat_arg'] as String?,
        sound: map['sound'] as String?,
        vibrate: (map['vibrate'] as int? ?? 1) == 1,
        snoozeMinutes: map['snooze_minutes'] as int? ?? 10,
        enabled: (map['enabled'] as int? ?? 1) == 1,
        createdAt: map['created_at'] as int? ?? 0,
      );

  Reminder copyWith({
    int? id,
    String? title,
    String? note,
    int? hour,
    int? minute,
    RepeatRule? repeatRule,
    String? repeatArg,
    String? sound,
    bool? vibrate,
    int? snoozeMinutes,
    bool? enabled,
    int? createdAt,
  }) =>
      Reminder(
        id: id ?? this.id,
        title: title ?? this.title,
        note: note ?? this.note,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        repeatRule: repeatRule ?? this.repeatRule,
        repeatArg: repeatArg ?? this.repeatArg,
        sound: sound ?? this.sound,
        vibrate: vibrate ?? this.vibrate,
        snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
        enabled: enabled ?? this.enabled,
        createdAt: createdAt ?? this.createdAt,
      );
}