/// Application-wide configuration and API endpoints.
class AppConfig {
  AppConfig._();

  /// Developer branding.
  static const String developerName = 'msoms.ai';
  static const String developerUrl = 'https://msoms.ai';

  /// Default Gemini API key can be injected at build time via:
  /// `flutter build --dart-define=GEMINI_API_KEY=your_key_here`
  /// or configured at runtime in the Settings screen.
  static const String defaultGeminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Gemini model identifier (Hydrogen / Medium capability tier).
  /// Configurable via `--dart-define=GEMINI_MODEL=...` or in Settings.
  static const String defaultGeminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  /// Gemini Generative Language REST base URL.
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  /// Open Food Facts API v2 base URL.
  static const String openFoodFactsWorldUrl = 'https://world.openfoodfacts.org';

  /// Open Beauty Facts fallback API URL.
  static const String openBeautyFactsUrl = 'https://world.openbeautyfacts.org';

  /// Open exchange rate API (base AED).
  static const String exchangeRateApiUrl =
      'https://open.er-api.com/v6/latest/AED';
}
