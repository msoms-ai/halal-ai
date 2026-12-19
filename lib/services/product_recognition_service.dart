import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/config/app_config.dart';
import '../models/country_info.dart';
import '../models/scan_result.dart';
import 'currency_service.dart';
import 'gemini_service.dart';
import 'halal_analyzer.dart';

/// Orchestrates barcode lookup (Open Food Facts + country library + Gemini AI)
/// and full product image recognition (Gemini Vision AI).
class ProductRecognitionService {
  ProductRecognitionService({
    http.Client? client,
    GeminiService? geminiService,
    CurrencyService? currencyService,
  })  : _client = client ?? http.Client(),
        _geminiService = geminiService ?? GeminiService(),
        _currencyService = currencyService ?? CurrencyService();

  final http.Client _client;
  final GeminiService _geminiService;
  final CurrencyService _currencyService;

  /// Recognizes a product by barcode. Returns `null` if unrecognized so it is
  /// never saved to the local database.
  Future<ScanResult?> recognizeByBarcode({
    required String barcode,
    required CountryInfo country,
    required bool isArabic,
    required String geminiApiKey,
    required String geminiModel,
  }) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    final openData = await _lookupOpenSources(cleanBarcode, country);

    if (openData != null) {
      // Enrich with Gemini AI when an API key is available for localized
      // description, regional Halal/Haram verification, and local pricing.
      GeminiProductPayload? aiEnriched;
      if (geminiApiKey.trim().isNotEmpty) {
        try {
          aiEnriched = await _geminiService.analyzeBarcodeContext(
            barcode: cleanBarcode,
            knownName: openData.name,
            knownBrand: openData.brand,
            knownIngredients: openData.ingredients,
            apiKey: geminiApiKey,
            model: geminiModel,
            country: country,
            isArabic: isArabic,
          );
        } catch (_) {}
      }

      if (aiEnriched != null && aiEnriched.recognized) {
        final priceAed = await _currencyService.convertToAed(
          aiEnriched.averagePrice,
          aiEnriched.currencyCode,
        );
        return ScanResult(
          barcode: cleanBarcode,
          productName: aiEnriched.productName.isNotEmpty
              ? aiEnriched.productName
              : openData.name,
          brand: aiEnriched.brand ?? openData.brand,
          description: aiEnriched.description,
          ingredients: aiEnriched.ingredients.isNotEmpty
              ? aiEnriched.ingredients
              : openData.ingredients,
          status: aiEnriched.status,
          haramReason: aiEnriched.status == HalalStatus.haram
              ? aiEnriched.haramReason
              : null,
          imageUrl: openData.imageUrl,
          averagePrice: aiEnriched.averagePrice,
          currencyCode: aiEnriched.currencyCode,
          priceInAed: priceAed,
          countryCode: country.isoCode,
          scanMethod: ScanMethod.barcode,
          source: '${openData.source} + Gemini AI',
          createdAt: DateTime.now(),
        );
      }

      // Deterministic offline/no-key evaluation.
      final verdict = HalalAnalyzer.evaluate(
        ingredients: openData.ingredients,
        labelsTags: openData.labelsTags,
        isArabic: isArabic,
      );

      return ScanResult(
        barcode: cleanBarcode,
        productName: openData.name,
        brand: openData.brand,
        description: openData.description.isNotEmpty
            ? openData.description
            : (openData.brand != null
                ? '${openData.brand} - ${openData.name}'
                : openData.name),
        ingredients: openData.ingredients,
        status: verdict.status,
        haramReason: verdict.haramReason,
        imageUrl: openData.imageUrl,
        averagePrice: null,
        currencyCode: country.currencyCode,
        priceInAed: null,
        countryCode: country.isoCode,
        scanMethod: ScanMethod.barcode,
        source: openData.source,
        createdAt: DateTime.now(),
      );
    }

    // Fallback: ask Gemini AI if it can reliably identify this barcode in the user's country.
    if (geminiApiKey.trim().isNotEmpty) {
      try {
        final aiOnly = await _geminiService.analyzeBarcodeContext(
          barcode: cleanBarcode,
          apiKey: geminiApiKey,
          model: geminiModel,
          country: country,
          isArabic: isArabic,
        );
        if (aiOnly != null &&
            aiOnly.recognized &&
            aiOnly.productName.isNotEmpty) {
          final priceAed = await _currencyService.convertToAed(
            aiOnly.averagePrice,
            aiOnly.currencyCode,
          );
          return ScanResult(
            barcode: cleanBarcode,
            productName: aiOnly.productName,
            brand: aiOnly.brand,
            description: aiOnly.description,
            ingredients: aiOnly.ingredients,
            status: aiOnly.status,
            haramReason:
                aiOnly.status == HalalStatus.haram ? aiOnly.haramReason : null,
            averagePrice: aiOnly.averagePrice,
            currencyCode: aiOnly.currencyCode,
            priceInAed: priceAed,
            countryCode: country.isoCode,
            scanMethod: ScanMethod.barcode,
            source: 'Gemini AI',
            createdAt: DateTime.now(),
          );
        }
      } catch (_) {}
    }

    return null;
  }

  /// Recognizes a product from a full camera/gallery image using Gemini AI.
  /// Deletes any temporary image and returns `null` if recognition fails.
  Future<ScanResult?> recognizeByImage({
    required File tempImageFile,
    required CountryInfo country,
    required bool isArabic,
    required String geminiApiKey,
    required String geminiModel,
  }) async {
    try {
      final payload = await _geminiService.analyzeProductImage(
        imageFile: tempImageFile,
        apiKey: geminiApiKey,
        model: geminiModel,
        country: country,
        isArabic: isArabic,
      );

      if (payload == null ||
          !payload.recognized ||
          payload.productName.isEmpty) {
        await _safeDelete(tempImageFile);
        return null;
      }

      final persistedImagePath = await _persistImage(tempImageFile);
      final priceAed = await _currencyService.convertToAed(
        payload.averagePrice,
        payload.currencyCode,
      );

      return ScanResult(
        productName: payload.productName,
        brand: payload.brand,
        description: payload.description,
        ingredients: payload.ingredients,
        status: payload.status,
        haramReason:
            payload.status == HalalStatus.haram ? payload.haramReason : null,
        imagePath: persistedImagePath,
        averagePrice: payload.averagePrice,
        currencyCode: payload.currencyCode,
        priceInAed: priceAed,
        countryCode: country.isoCode,
        scanMethod: ScanMethod.image,
        source: 'Gemini AI Vision',
        createdAt: DateTime.now(),
      );
    } on MissingApiKeyException {
      await _safeDelete(tempImageFile);
      rethrow;
    } catch (_) {
      await _safeDelete(tempImageFile);
      return null;
    }
  }

  Future<_OpenSourceProduct?> _lookupOpenSources(
    String barcode,
    CountryInfo country,
  ) async {
    final endpoints = <String>[
      if (country.openFoodFactsSubdomain != 'world')
        'https://${country.openFoodFactsSubdomain}.openfoodfacts.org/api/v2/product/$barcode.json',
      '${AppConfig.openFoodFactsWorldUrl}/api/v2/product/$barcode.json',
      '${AppConfig.openBeautyFactsUrl}/api/v2/product/$barcode.json',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client.get(
          Uri.parse(url),
          headers: {'User-Agent': 'HalalOrNotApp/1.0 (msoms.ai)'},
        ).timeout(const Duration(seconds: 7));

        if (response.statusCode != 200) continue;
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['status'] != 1) continue;

        final product = data['product'] as Map<String, dynamic>?;
        if (product == null) continue;

        final name = (product['product_name_ar'] as String?)?.trim().isNotEmpty ==
                true
            ? (product['product_name_ar'] as String).trim()
            : (product['product_name'] as String? ??
                    product['generic_name'] as String? ??
                    '')
                .trim();

        if (name.isEmpty) continue;

        final brand = (product['brands'] as String?)?.trim();
        final description = (product['generic_name_ar'] as String?)?.trim() ??
            (product['generic_name'] as String?)?.trim() ??
            (product['categories'] as String?)?.trim() ??
            '';

        final rawIngredientsText =
            (product['ingredients_text_ar'] as String?)?.trim().isNotEmpty ==
                    true
                ? (product['ingredients_text_ar'] as String).trim()
                : (product['ingredients_text_en'] as String?)?.trim().isNotEmpty ==
                        true
                    ? (product['ingredients_text_en'] as String).trim()
                    : (product['ingredients_text'] as String? ?? '').trim();

        final ingredients = rawIngredientsText.isNotEmpty
            ? rawIngredientsText
                .split(RegExp(r'[,،;]'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : <String>[];

        final labelsTags = (product['labels_tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];

        final imageUrl = (product['image_front_url'] as String?) ??
            (product['image_url'] as String?);

        final source = url.contains('openbeautyfacts')
            ? 'Open Beauty Facts'
            : 'Open Food Facts (${country.isoCode})';

        return _OpenSourceProduct(
          name: name,
          brand: brand,
          description: description,
          ingredients: ingredients,
          labelsTags: labelsTags,
          imageUrl: imageUrl,
          source: source,
        );
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<String> _persistImage(File tempFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'scan_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    final ext = p.extension(tempFile.path).isNotEmpty
        ? p.extension(tempFile.path)
        : '.jpg';
    final destPath = p.join(
      imagesDir.path,
      'product_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    final saved = await tempFile.copy(destPath);
    return saved.path;
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}

class _OpenSourceProduct {
  const _OpenSourceProduct({
    required this.name,
    this.brand,
    required this.description,
    required this.ingredients,
    required this.labelsTags,
    this.imageUrl,
    required this.source,
  });

  final String name;
  final String? brand;
  final String description;
  final List<String> ingredients;
  final List<String> labelsTags;
  final String? imageUrl;
  final String source;
}
