import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';

/// Converts local product prices into UAE Dirhams (AED) using live rates
/// with cached and built-in fallbacks.
class CurrencyService {
  CurrencyService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _cacheKey = 'cached_aed_rates_v1';
  static const String _cacheTimeKey = 'cached_aed_rates_ts_v1';

  /// Fallback rates expressed as: 1 AED = X <currency>
  static const Map<String, double> _fallbackRatesFromAed = {
    'AED': 1.0,
    'USD': 0.27229,
    'EUR': 0.251,
    'GBP': 0.214,
    'SAR': 1.0211,
    'QAR': 0.9912,
    'KWD': 0.0837,
    'BHD': 0.1027,
    'OMR': 0.1048,
    'EGP': 13.5,
    'JOD': 0.193,
    'TRY': 9.45,
    'MYR': 1.21,
    'IDR': 4350.0,
    'CAD': 0.382,
    'AUD': 0.422,
    'INR': 23.1,
    'PKR': 75.8,
  };

  Map<String, double>? _memoryRates;

  Future<Map<String, double>> _getRatesFromAed() async {
    if (_memoryRates != null) return _memoryRates!;

    final prefs = await SharedPreferences.getInstance();
    final cachedJson = prefs.getString(_cacheKey);
    final cachedTs = prefs.getInt(_cacheTimeKey) ?? 0;
    final isFresh = DateTime.now().millisecondsSinceEpoch - cachedTs <
        const Duration(hours: 24).inMilliseconds;

    if (cachedJson != null && isFresh) {
      final decoded = _decodeRates(cachedJson);
      if (decoded.isNotEmpty) {
        _memoryRates = decoded;
        return decoded;
      }
    }

    try {
      final response = await _client
          .get(Uri.parse(AppConfig.exchangeRateApiUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rawRates = data['rates'] as Map<String, dynamic>?;
        if (rawRates != null && rawRates.isNotEmpty) {
          final parsed = <String, double>{};
          rawRates.forEach((key, value) {
            if (value is num && value > 0) {
              parsed[key.toUpperCase()] = value.toDouble();
            }
          });
          if (parsed.isNotEmpty) {
            _memoryRates = parsed;
            await prefs.setString(_cacheKey, jsonEncode(parsed));
            await prefs.setInt(
              _cacheTimeKey,
              DateTime.now().millisecondsSinceEpoch,
            );
            return parsed;
          }
        }
      }
    } catch (_) {
      // Fall through to stale cache or built-in fallback.
    }

    if (cachedJson != null) {
      final decoded = _decodeRates(cachedJson);
      if (decoded.isNotEmpty) {
        _memoryRates = decoded;
        return decoded;
      }
    }

    _memoryRates = Map<String, double>.from(_fallbackRatesFromAed);
    return _memoryRates!;
  }

  Map<String, double> _decodeRates(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key.toUpperCase(), (value as num).toDouble()),
      );
    } catch (_) {
      return const {};
    }
  }

  /// Converts [amount] in [fromCurrency] to UAE AED.
  Future<double?> convertToAed(double? amount, String fromCurrency) async {
    if (amount == null) return null;
    final code = fromCurrency.toUpperCase();
    if (code == 'AED') return amount;

    final ratesFromAed = await _getRatesFromAed();
    final rate = ratesFromAed[code] ?? _fallbackRatesFromAed[code];
    if (rate == null || rate <= 0) return null;

    // Since rate is (1 AED = rate * CURRENCY), 1 CURRENCY = 1 / rate AED.
    return amount / rate;
  }
}
