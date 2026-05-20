import 'package:shared_preferences/shared_preferences.dart';

/// Singleton repository for app-wide settings stored in [SharedPreferences].
class SettingsRepository {
  static const String _restDurationKey = 'default_rest_duration_seconds';

  static SettingsRepository? _instance;
  static SettingsRepository get instance =>
      _instance ??= SettingsRepository._();

  int _defaultRestDurationSeconds = 90;

  int get defaultRestDurationSeconds => _defaultRestDurationSeconds;

  SettingsRepository._();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _defaultRestDurationSeconds = prefs.getInt(_restDurationKey) ?? 90;
  }

  Future<void> setDefaultRestDurationSeconds(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_restDurationKey, seconds);
    _defaultRestDurationSeconds = seconds;
  }
}
