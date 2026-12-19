import 'package:flutter_test/flutter_test.dart';
import 'package:halal_or_not/models/scan_result.dart';

void main() {
  group('ScanResult', () {
    test('serializes and deserializes to SQLite map cleanly', () {
      final original = ScanResult(
        id: 1,
        barcode: '6291003000123',
        productName: 'Organic Dates',
        brand: 'Al Barakah',
        description: 'Fresh UAE dates',
        ingredients: const ['Dates'],
        status: HalalStatus.halal,
        averagePrice: 12.50,
        currencyCode: 'AED',
        priceInAed: 12.50,
        countryCode: 'AE',
        scanMethod: ScanMethod.barcode,
        source: 'Open Food Facts (AE)',
        createdAt: DateTime.utc(2026, 12, 18, 10, 0),
      );

      final map = original.toMap();
      final restored = ScanResult.fromMap(map);

      expect(restored.id, 1);
      expect(restored.barcode, '6291003000123');
      expect(restored.productName, 'Organic Dates');
      expect(restored.status, HalalStatus.halal);
      expect(restored.ingredients, ['Dates']);
      expect(restored.averagePrice, 12.50);
      expect(restored.priceInAed, 12.50);
      expect(restored.scanMethod, ScanMethod.barcode);
    });
  });
}
