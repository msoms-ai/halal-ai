import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../models/country_info.dart';
import '../models/scan_result.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';

/// Central application state for theme, language (Arabic primary),
/// active country, Gemini API settings, and persisted scan history.
class AppProvider extends ChangeNotifier {
  AppProvider({
    DatabaseService? databaseService,
    LocationService? locationService,
  })  : _db = databaseService ?? DatabaseService.instance,
        _locationService = locationService ?? LocationService();

  final DatabaseService _db;
  final LocationService _locationService;

  static const String _keyLanguage = 'app_language_code';
  static const String _keyThemeDark = 'app_theme_dark';
  static const String _keyCountry = 'app_country_iso';
  static const String _keyGeminiApiKey = 'gemini_api_key';
  static const String _keyGeminiModel = 'gemini_model';

  Locale _locale = const Locale('ar');
  ThemeMode _themeMode = ThemeMode.light;
  CountryInfo _country = CountryInfo.byIsoCode('AE');
  String _geminiApiKey = AppConfig.defaultGeminiApiKey;
  String _geminiModel = AppConfig.defaultGeminiModel;
  List<ScanResult> _history = const [];
  bool _initialized = false;

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  CountryInfo get country => _country;
  String get geminiApiKey => _geminiApiKey;
  String get geminiModel => _geminiModel;
  List<ScanResult> get history => _history;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    final langCode = prefs.getString(_keyLanguage) ?? 'ar';
    _locale = Locale(langCode == 'en' ? 'en' : 'ar');

    final isDark = prefs.getBool(_keyThemeDark) ?? false;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;

    final countryIso = prefs.getString(_keyCountry) ?? 'AE';
    _country = CountryInfo.byIsoCode(countryIso);

    final storedKey = prefs.getString(_keyGeminiApiKey);
    if (storedKey != null && storedKey.isNotEmpty) {
      _geminiApiKey = storedKey;
    }

    final storedModel = prefs.getString(_keyGeminiModel);
    if (storedModel != null && storedModel.isNotEmpty) {
      _geminiModel = storedModel;
    }

    _history = await _db.getAllScans();
    _initialized = true;
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) async {
    final normalized = languageCode == 'en' ? 'en' : 'ar';
    _locale = Locale(normalized);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, normalized);
  }

  Future<void> toggleLanguage() async {
    await setLanguage(isArabic ? 'en' : 'ar');
  }

  Future<void> setDarkMode(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyThemeDark, isDark);
  }

  Future<void> toggleTheme() async {
    await setDarkMode(!isDarkMode);
  }

  Future<void> setCountry(CountryInfo country) async {
    _country = country;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCountry, country.isoCode);
  }

  Future<CountryInfo?> autoDetectCountry() async {
    final iso = await _locationService.detectCurrentCountryIso();
    if (iso == null) return null;
    final detected = CountryInfo.byIsoCode(iso);
    await setCountry(detected);
    return detected;
  }

  Future<void> saveGeminiConfig({
    required String apiKey,
    required String model,
  }) async {
    _geminiApiKey = apiKey.trim();
    _geminiModel = model.trim().isEmpty
        ? AppConfig.defaultGeminiModel
        : model.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyGeminiApiKey, _geminiApiKey);
    await prefs.setString(_keyGeminiModel, _geminiModel);
  }

  Future<ScanResult> addSuccessfulScan(ScanResult result) async {
    final saved = await _db.insertScan(result);
    _history = [saved, ..._history];
    notifyListeners();
    return saved;
  }

  Future<void> deleteScan(int id) async {
    await _db.deleteScan(id);
    _history = _history.where((item) => item.id != id).toList();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _db.clearAll();
    _history = const [];
    notifyListeners();
  }
}
