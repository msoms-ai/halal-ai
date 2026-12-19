import 'dart:convert';

enum HalalStatus { halal, haram }

enum ScanMethod { barcode, image }

/// Represents a successfully recognized product scan stored in local history.
class ScanResult {
  const ScanResult({
    this.id,
    this.barcode,
    required this.productName,
    this.brand,
    required this.description,
    required this.ingredients,
    required this.status,
    this.haramReason,
    this.imagePath,
    this.imageUrl,
    this.averagePrice,
    required this.currencyCode,
    this.priceInAed,
    required this.countryCode,
    required this.scanMethod,
    required this.source,
    required this.createdAt,
  });

  final int? id;
  final String? barcode;
  final String productName;
  final String? brand;
  final String description;
  final List<String> ingredients;
  final HalalStatus status;
  final String? haramReason;
  final String? imagePath;
  final String? imageUrl;
  final double? averagePrice;
  final String currencyCode;
  final double? priceInAed;
  final String countryCode;
  final ScanMethod scanMethod;
  final String source;
  final DateTime createdAt;

  bool get isHalal => status == HalalStatus.halal;

  ScanResult copyWith({
    int? id,
    String? barcode,
    String? productName,
    String? brand,
    String? description,
    List<String>? ingredients,
    HalalStatus? status,
    String? haramReason,
    String? imagePath,
    String? imageUrl,
    double? averagePrice,
    String? currencyCode,
    double? priceInAed,
    String? countryCode,
    ScanMethod? scanMethod,
    String? source,
    DateTime? createdAt,
  }) {
    return ScanResult(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      status: status ?? this.status,
      haramReason: haramReason ?? this.haramReason,
      imagePath: imagePath ?? this.imagePath,
      imageUrl: imageUrl ?? this.imageUrl,
      averagePrice: averagePrice ?? this.averagePrice,
      currencyCode: currencyCode ?? this.currencyCode,
      priceInAed: priceInAed ?? this.priceInAed,
      countryCode: countryCode ?? this.countryCode,
      scanMethod: scanMethod ?? this.scanMethod,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'barcode': barcode,
      'product_name': productName,
      'brand': brand,
      'description': description,
      'ingredients_json': jsonEncode(ingredients),
      'status': status.name,
      'haram_reason': haramReason,
      'image_path': imagePath,
      'image_url': imageUrl,
      'average_price': averagePrice,
      'currency_code': currencyCode,
      'price_in_aed': priceInAed,
      'country_code': countryCode,
      'scan_method': scanMethod.name,
      'source': source,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ScanResult.fromMap(Map<String, dynamic> map) {
    List<String> parsedIngredients = const [];
    final rawIngredients = map['ingredients_json'] as String?;
    if (rawIngredients != null && rawIngredients.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawIngredients);
        if (decoded is List) {
          parsedIngredients = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    return ScanResult(
      id: map['id'] as int?,
      barcode: map['barcode'] as String?,
      productName: (map['product_name'] as String?) ?? '',
      brand: map['brand'] as String?,
      description: (map['description'] as String?) ?? '',
      ingredients: parsedIngredients,
      status: (map['status'] as String?) == 'haram'
          ? HalalStatus.haram
          : HalalStatus.halal,
      haramReason: map['haram_reason'] as String?,
      imagePath: map['image_path'] as String?,
      imageUrl: map['image_url'] as String?,
      averagePrice: (map['average_price'] as num?)?.toDouble(),
      currencyCode: (map['currency_code'] as String?) ?? 'AED',
      priceInAed: (map['price_in_aed'] as num?)?.toDouble(),
      countryCode: (map['country_code'] as String?) ?? 'AE',
      scanMethod: (map['scan_method'] as String?) == 'image'
          ? ScanMethod.image
          : ScanMethod.barcode,
      source: (map['source'] as String?) ?? 'Open Food Facts',
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
