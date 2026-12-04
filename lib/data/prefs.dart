import 'package:shared_preferences/shared_preferences.dart';

/// One place that owns every persisted key, so a schema change happens once.
///
/// Everything except the API key lives in shared_preferences as JSON. The key
/// itself is encrypted by the platform keystore in secrets.dart.
class Prefs {
  Prefs._(this._prefs);

  static const String _kScheme = 'sophia.scheme.v1';
  static const String _kTopics = 'sophia.topics.v1';
  static const String _kSaved = 'sophia.saved.v1';
  static const String _kCurrent = 'sophia.current.v1';
  static const String _kSeen = 'sophia.seen.v1';
  static const String _kOnboarding = 'sophia.onboarding.v1';
  static const String _kReminders = 'sophia.reminders.v1';
  static const String _kWidget = 'sophia.widget.v1';

  final SharedPreferences _prefs;

  static Future<Prefs> load() async => Prefs._(await SharedPreferences.getInstance());

  SharedPreferences get raw => _prefs;

  String? read(String key) => _prefs.getString(key);
  Future<void> write(String key, String value) => _prefs.setString(key, value);
  Future<void> remove(String key) => _prefs.remove(key);

  static const scheme = _kScheme;
  static const topics = _kTopics;
  static const saved = _kSaved;
  static const current = _kCurrent;
  static const seen = _kSeen;
  static const onboarding = _kOnboarding;
  static const reminders = _kReminders;
  static const widget = _kWidget;
}