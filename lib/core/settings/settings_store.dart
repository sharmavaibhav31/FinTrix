import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemePreference { system, light, dark }

/// Persistent app settings backed by [SharedPreferences].
/// Loaded before [runApp] so the initial frame has the saved theme and
/// privacy preferences without a visual flash (FR-SEC-02, FR-SEC-06).
class SettingsStore extends ChangeNotifier {
  static const String _keyTheme = 'fintrix_theme_mode';
  static const String _keyHideAmounts = 'fintrix_hide_amounts';
  static const String _keyCycleStartDay = 'fintrix_cycle_start_day';
  static const String _keyOnboardingDone = 'fintrix_onboarding_done';
  static const String _keyIncomeType = 'fintrix_income_type';
  static const String _keyMonthlyIncomePaise = 'fintrix_monthly_income_paise';
  static const String _keyLastCategoryId = 'fintrix_last_category_id';
  static const String _keyLastAccountId = 'fintrix_last_account_id';
  static const String _keyKeepRawCaptureText = 'fintrix_keep_raw_capture_text';
  static const String _keyTriggeredAlerts = 'fintrix_triggered_budget_alerts';

  final SharedPreferences _prefs;

  AppThemePreference _themePreference;
  bool _hideAmounts;
  int _cycleStartDay;
  bool _onboardingDone;
  String _incomeType;
  int _monthlyIncomePaise;
  String? _lastCategoryId;
  String? _lastAccountId;
  bool _keepRawCaptureText;
  Set<String> _triggeredAlerts;

  SettingsStore._(
    this._prefs, {
    required AppThemePreference themePreference,
    required bool hideAmounts,
    required int cycleStartDay,
    required bool onboardingDone,
    required String incomeType,
    required int monthlyIncomePaise,
    required String? lastCategoryId,
    required String? lastAccountId,
    required bool keepRawCaptureText,
    required Set<String> triggeredAlerts,
  })  : _themePreference = themePreference,
        _hideAmounts = hideAmounts,
        _cycleStartDay = cycleStartDay,
        _onboardingDone = onboardingDone,
        _incomeType = incomeType,
        _monthlyIncomePaise = monthlyIncomePaise,
        _lastCategoryId = lastCategoryId,
        _lastAccountId = lastAccountId,
        _keepRawCaptureText = keepRawCaptureText,
        _triggeredAlerts = triggeredAlerts;

  static Future<SettingsStore> load([SharedPreferences? providedPrefs]) async {
    final prefs = providedPrefs ?? await SharedPreferences.getInstance();
    final rawTheme = prefs.getString(_keyTheme);
    final theme = AppThemePreference.values.firstWhere(
      (e) => e.name == rawTheme,
      orElse: () => AppThemePreference.system,
    );
    final hideAmounts = prefs.getBool(_keyHideAmounts) ?? false;
    final rawDay = prefs.getInt(_keyCycleStartDay) ?? 1;
    final cycleStartDay = rawDay.clamp(1, 31);
    final onboardingDone = prefs.getBool(_keyOnboardingDone) ?? false;
    final incomeType = prefs.getString(_keyIncomeType) ?? 'Salaried';
    final monthlyIncomePaise = prefs.getInt(_keyMonthlyIncomePaise) ?? 0;
    final lastCategoryId = prefs.getString(_keyLastCategoryId);
    final lastAccountId = prefs.getString(_keyLastAccountId);
    final keepRawCaptureText = prefs.getBool(_keyKeepRawCaptureText) ?? false;
    final triggeredAlerts =
        (prefs.getStringList(_keyTriggeredAlerts) ?? const <String>[]).toSet();

    return SettingsStore._(
      prefs,
      themePreference: theme,
      hideAmounts: hideAmounts,
      cycleStartDay: cycleStartDay,
      onboardingDone: onboardingDone,
      incomeType: incomeType,
      monthlyIncomePaise: monthlyIncomePaise,
      lastCategoryId: lastCategoryId,
      lastAccountId: lastAccountId,
      keepRawCaptureText: keepRawCaptureText,
      triggeredAlerts: triggeredAlerts,
    );
  }

  AppThemePreference get themePreference => _themePreference;
  bool get hideAmounts => _hideAmounts;
  int get cycleStartDay => _cycleStartDay;
  bool get onboardingDone => _onboardingDone;
  String get incomeType => _incomeType;
  int get monthlyIncomePaise => _monthlyIncomePaise;
  String? get lastCategoryId => _lastCategoryId;
  String? get lastAccountId => _lastAccountId;
  bool get keepRawCaptureText => _keepRawCaptureText;
  Set<String> get triggeredAlerts => Set.unmodifiable(_triggeredAlerts);

  ThemeMode get themeMode {
    switch (_themePreference) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  Future<void> setThemePreference(AppThemePreference value) async {
    if (_themePreference == value) return;
    _themePreference = value;
    await _prefs.setString(_keyTheme, value.name);
    notifyListeners();
  }

  Future<void> setHideAmounts(bool value) async {
    if (_hideAmounts == value) return;
    _hideAmounts = value;
    await _prefs.setBool(_keyHideAmounts, value);
    notifyListeners();
  }

  Future<void> setCycleStartDay(int day) async {
    final clamped = day.clamp(1, 31);
    if (_cycleStartDay == clamped) return;
    _cycleStartDay = clamped;
    await _prefs.setInt(_keyCycleStartDay, clamped);
    notifyListeners();
  }

  Future<void> setOnboardingDone(bool value) async {
    if (_onboardingDone == value) return;
    _onboardingDone = value;
    await _prefs.setBool(_keyOnboardingDone, value);
    notifyListeners();
  }

  Future<void> setIncomeProfile({
    required String incomeType,
    required int monthlyIncomePaise,
  }) async {
    _incomeType = incomeType;
    _monthlyIncomePaise = monthlyIncomePaise;
    await _prefs.setString(_keyIncomeType, incomeType);
    await _prefs.setInt(_keyMonthlyIncomePaise, monthlyIncomePaise);
    notifyListeners();
  }

  Future<void> setLastUsedDefaults({
    String? categoryId,
    String? accountId,
  }) async {
    if (categoryId != null) {
      _lastCategoryId = categoryId;
      await _prefs.setString(_keyLastCategoryId, categoryId);
    }
    if (accountId != null) {
      _lastAccountId = accountId;
      await _prefs.setString(_keyLastAccountId, accountId);
    }
    notifyListeners();
  }

  Future<void> setKeepRawCaptureText(bool value) async {
    if (_keepRawCaptureText == value) return;
    _keepRawCaptureText = value;
    await _prefs.setBool(_keyKeepRawCaptureText, value);
    notifyListeners();
  }

  Future<void> markAlertTriggered(String alertKey) async {
    if (_triggeredAlerts.contains(alertKey)) return;
    _triggeredAlerts = {..._triggeredAlerts, alertKey};
    await _prefs.setStringList(_keyTriggeredAlerts, _triggeredAlerts.toList());
    notifyListeners();
  }
}

