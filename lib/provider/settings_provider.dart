import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferenze dell'utente salvate sul dispositivo (tema, lingua, notifiche,
/// feedback aptico). Sono scelte personali della singola installazione: non
/// hanno nulla a che vedere con l'account, quindi restano in
/// SharedPreferences e sopravvivono al logout.
///
/// I mirror `static` servono ai punti dell'app che non hanno un
/// `BuildContext` sotto mano (per esempio `NotificationService`, che gira
/// anche in background): leggere un `bool` statico e' immediato e non
/// obbliga a rendere asincrono ogni chiamante.
class SettingsProvider extends ChangeNotifier {
  static const _kThemeMode = 'settings_theme_mode';
  static const _kLanguage = 'settings_language';
  static const _kNotifications = 'settings_notifications_enabled';
  static const _kGradeNotifications = 'settings_notifications_grades';
  static const _kUpdateNotifications = 'settings_notifications_updates';
  static const _kHaptics = 'settings_haptics_enabled';

  // ---- Mirror statici, per chi non ha un BuildContext ----
  // Le notifiche partono SPENTE: mandare avvisi (e chiedere il permesso di
  // sistema) senza che l'utente lo abbia scelto non e' accettabile.
  static bool notificationsEnabled = false;
  static bool gradeNotificationsEnabled = true;
  static bool updateNotificationsEnabled = true;
  static bool hapticsEnabled = true;

  ThemeMode _themeMode = ThemeMode.system;

  /// `null` = segui la lingua del sistema.
  Locale? _locale;

  bool _notifications = false;
  bool _gradeNotifications = true;
  bool _updateNotifications = true;
  bool _haptics = true;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  Locale? get locale => _locale;

  /// `'system'`, `'it'` o `'en'`: comodo per i selettori della UI.
  String get languageCode => _locale?.languageCode ?? 'system';

  bool get notifications => _notifications;
  bool get gradeNotifications => _gradeNotifications;
  bool get updateNotifications => _updateNotifications;
  bool get haptics => _haptics;
  bool get loaded => _loaded;

  /// Letta una sola volta all'avvio, prima del primo frame: cosi' l'app non
  /// parte in chiaro per poi "sbattere" in scuro dopo qualche millisecondo.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _themeMode = _decodeThemeMode(prefs.getString(_kThemeMode));
      final lang = prefs.getString(_kLanguage);
      _locale = (lang == null || lang == 'system') ? null : Locale(lang);
      _notifications = prefs.getBool(_kNotifications) ?? false;
      _gradeNotifications = prefs.getBool(_kGradeNotifications) ?? true;
      _updateNotifications = prefs.getBool(_kUpdateNotifications) ?? true;
      _haptics = prefs.getBool(_kHaptics) ?? true;
    } catch (_) {
      // Storage non disponibile: si resta sui default, l'app deve partire
      // comunque.
    }
    _syncStatics();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _write((p) => p.setString(_kThemeMode, _encodeThemeMode(mode)));
  }

  /// `null` per tornare a seguire la lingua del sistema.
  Future<void> setLocale(Locale? locale) async {
    if (_locale?.languageCode == locale?.languageCode) return;
    _locale = locale;
    notifyListeners();
    await _write(
        (p) => p.setString(_kLanguage, locale?.languageCode ?? 'system'));
  }

  Future<void> setNotifications(bool value) async {
    _notifications = value;
    _syncStatics();
    notifyListeners();
    await _write((p) => p.setBool(_kNotifications, value));
  }

  Future<void> setGradeNotifications(bool value) async {
    _gradeNotifications = value;
    _syncStatics();
    notifyListeners();
    await _write((p) => p.setBool(_kGradeNotifications, value));
  }

  Future<void> setUpdateNotifications(bool value) async {
    _updateNotifications = value;
    _syncStatics();
    notifyListeners();
    await _write((p) => p.setBool(_kUpdateNotifications, value));
  }

  Future<void> setHaptics(bool value) async {
    _haptics = value;
    _syncStatics();
    notifyListeners();
    await _write((p) => p.setBool(_kHaptics, value));
  }

  void _syncStatics() {
    notificationsEnabled = _notifications;
    gradeNotificationsEnabled = _notifications && _gradeNotifications;
    updateNotificationsEnabled = _notifications && _updateNotifications;
    hapticsEnabled = _haptics;
  }

  Future<void> _write(Future<void> Function(SharedPreferences) action) async {
    try {
      action(await SharedPreferences.getInstance());
    } catch (_) {
      // La preferenza resta comunque applicata per questa sessione.
    }
  }

  static ThemeMode _decodeThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _encodeThemeMode(ThemeMode mode) {
    if (mode == ThemeMode.light) return 'light';
    if (mode == ThemeMode.dark) return 'dark';
    return 'system';
  }
}
