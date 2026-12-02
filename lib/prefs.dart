import 'package:shared_preferences/shared_preferences.dart';

/// Values that are not per reminder: what a new reminder starts with, and
/// whether the battery guide has been shown once.
class Prefs {
  Prefs._(this._p);

  final SharedPreferences _p;

  static const _kVibrate = 'default_vibrate';
  static const _kSnooze = 'default_snooze';
  static const _kSound = 'default_sound';
  static const _kGuideSeen = 'battery_guide_seen';

  static Future<Prefs> load() async => Prefs._(await SharedPreferences.getInstance());

  bool get defaultVibrate => _p.getBool(_kVibrate) ?? true;
  int get defaultSnooze => _p.getInt(_kSnooze) ?? 10;

  /// Null means the system default sound; the only value until custom sounds
  /// ship, because Android binds sound to the notification channel.
  String? get defaultSound => _p.getString(_kSound);

  bool get guideSeen => _p.getBool(_kGuideSeen) ?? false;

  Future<void> setDefaultVibrate(bool value) => _p.setBool(_kVibrate, value);
  Future<void> setDefaultSnooze(int minutes) => _p.setInt(_kSnooze, minutes);
  Future<void> setGuideSeen() => _p.setBool(_kGuideSeen, true);
}