import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/country_info.dart';
import '../models/scan_result.dart';

class MissingApiKeyException implements Exception {
  const MissingApiKeyException();
}

class GeminiProductPayload {
  const GeminiProductPayload({
    required this.recognized,
    required this.productName,
    this.brand,
    required this.description,
    required this.ingredients,
    required this.status,
    this.haramReason,
    this.averagePrice,
    required this.currencyCode,
  });

  final bool recognized;
  final String productName;
  final String? brand;
  final String description;
  final List<String> ingredients;
  final HalalStatus status;
  final String? haramReason;
  final double? averagePrice;
  final String currencyCode;

  factory GeminiProductPayload.fromJson(
    Map<String, dynamic> json,
    String fallbackCurrency,
  ) {
    final recognized = json['recognized'] == true;
    final rawStatus = (json['status'] as String? ?? 'halal').toLowerCase().trim();
    final status = rawStatus == 'haram' ? HalalStatus.haram : HalalStatus.halal;

    final rawIngredients = json['ingredients'];
    final ingredients = rawIngredients is List
        ? rawIngredients
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    final rawPrice = json['average_price'];
    double? price;
    if (rawPrice is num) {
      price = rawPrice.toDouble();
    } else if (rawPrice is String) {
      price = double.tryParse(rawPrice.replaceAll(RegExp(r'[^0-9.]'), ''));
    }

    return GeminiProductPayload(
      recognized: recognized,
      productName: (json['product_name'] as String? ?? '').trim(),
      brand: (json['brand'] as String?)?.trim(),
      description: (json['description'] as String? ?? '').trim(),
      ingredients: ingredients,
      status: status,
      haramReason: (json['haram_reason'] as String?)?.trim(),
      averagePrice: price,
      currencyCode:
          (json['currency_code'] as String?)?.trim().toUpperCase() ??
              fallbackCurrency,
    );
  }
}

/// Integrates with Google Gemini API for product image recognition and
/// localized Halal/Haram + pricing analysis.
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<GeminiProductPayload?> analyzeProductImage({
    required File imageFile,
    required String apiKey,
    required String model,
    required CountryInfo country,
    required bool isArabic,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw const MissingApiKeyException();
    }

    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);
    final mimeType = _inferMimeType(imageFile.path);
    final targetLang = isArabic ? 'Arabic' : 'English';

    final prompt = '''
You are a strict Halal food & consumer product analyst.
The user is currently located in ${country.nameEn} (${country.isoCode}).
Use product libraries, regulatory standards, and retail pricing specific to ${country.nameEn}.
Respond ONLY with valid JSON (no markdown fences) in $targetLang for all descriptive text fields.

Analyze the product shown in the image:
1. If you cannot clearly identify a real commercial product from the image, set "recognized": false.
2. Determine whether it is "halal" or "haram" according to Islamic dietary/consumer law (check pork, lard, alcohol/ethanol, carmine/E120, non-halal gelatin, non-halal meat, etc.).
3. Provide the product description, full list of components/ingredients, average retail price in ${country.nameEn} in ${country.currencyCode}, and if "haram", the main reason it is Haram.

Required JSON schema:
{
  "recognized": boolean,
  "product_name": string,
  "brand": string or null,
  "description": string,
  "ingredients": [string],
  "status": "halal" | "haram",
  "haram_reason": string or null,
  "average_price": number or null,
  "currency_code": "${country.currencyCode}"
}
''';

    return _sendGenerateContent(
      apiKey: apiKey,
      model: model,
      parts: [
        {'text': prompt},
        {
          'inline_data': {
            'mime_type': mimeType,
            'data': base64Image,
          }
        },
      ],
      fallbackCurrency: country.currencyCode,
    );
  }

  Future<GeminiProductPayload?> analyzeBarcodeContext({
    required String barcode,
    String? knownName,
    String? knownBrand,
    List<String>? knownIngredients,
    required String apiKey,
    required String model,
    required CountryInfo country,
    required bool isArabic,
  }) async {
    if (apiKey.trim().isEmpty) return null;

    final targetLang = isArabic ? 'Arabic' : 'English';
    final hasKnownData = knownName != null && knownName.isNotEmpty;

    final prompt = '''
You are a strict Halal food & consumer product analyst.
The user is currently located in ${country.nameEn} (${country.isoCode}).
Use product libraries and retail pricing specific to ${country.nameEn} (${country.currencyCode}).
Respond ONLY with valid JSON (no markdown fences) in $targetLang for all descriptive text fields.

Product barcode: $barcode
${hasKnownData ? 'Open-source database match:\n- Name: $knownName\n- Brand: ${knownBrand ?? 'Unknown'}\n- Ingredients: ${(knownIngredients ?? []).join(', ')}' : 'No open-source match was found. Only set "recognized": true if you are confident about this exact barcode in ${country.nameEn}; otherwise set "recognized": false.'}

Required JSON schema:
{
  "recognized": boolean,
  "product_name": string,
  "brand": string or null,
  "description": string,
  "ingredients": [string],
  "status": "halal" | "haram",
  "haram_reason": string or null,
  "average_price": number or null,
  "currency_code": "${country.currencyCode}"
}
''';

    return _sendGenerateContent(
      apiKey: apiKey,
      model: model,
      parts: [
        {'text': prompt},
      ],
      fallbackCurrency: country.currencyCode,
    );
  }

  Future<GeminiProductPayload?> _sendGenerateContent({
    required String apiKey,
    required String model,
    required List<Map<String, dynamic>> parts,
    required String fallbackCurrency,
  }) async {
    final activeModel =
        model.trim().isEmpty ? AppConfig.defaultGeminiModel : model.trim();
    final uri = Uri.parse(
      '${AppConfig.geminiBaseUrl}/$activeModel:generateContent?key=${apiKey.trim()}',
    );

    final body = jsonEncode({
      'contents': [
        {'parts': parts}
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
      },
    });

    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode != 200) {
      return null;
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return null;

    final content = candidates.first['content'] as Map<String, dynamic>?;
    final respParts = content?['parts'] as List<dynamic>?;
    if (respParts == null || respParts.isEmpty) return null;

    var text = (respParts.first['text'] as String? ?? '').trim();
    text = text
        .replaceAll(RegExp(r'^```json\s*'), '')
        .replaceAll(RegExp(r'^```\s*'), '')
        .replaceAll(RegExp(r'\s*```$'), '')
        .trim();

    final jsonMap = jsonDecode(text) as Map<String, dynamic>;
    return GeminiProductPayload.fromJson(jsonMap, fallbackCurrency);
  }

  String _inferMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
