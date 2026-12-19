import 'package:flutter_test/flutter_test.dart';
import 'package:halal_or_not/models/scan_result.dart';
import 'package:halal_or_not/services/halal_analyzer.dart';

void main() {
  group('HalalAnalyzer', () {
    test('marks clean plant ingredients as Halal', () {
      final verdict = HalalAnalyzer.evaluate(
        ingredients: ['Water', 'Sugar', 'Cocoa butter', 'Salt'],
        labelsTags: const [],
        isArabic: false,
      );
      expect(verdict.status, HalalStatus.halal);
      expect(verdict.haramReason, isNull);
    });

    test('detects pork ingredients as Haram with reason', () {
      final verdict = HalalAnalyzer.evaluate(
        ingredients: ['Wheat flour', 'Lard', 'Salt'],
        labelsTags: const [],
        isArabic: false,
      );
      expect(verdict.status, HalalStatus.haram);
      expect(verdict.haramReason, isNotNull);
    });

    test('detects alcohol in Arabic mode with Arabic reason', () {
      final verdict = HalalAnalyzer.evaluate(
        ingredients: ['سكر', 'كحول', 'ماء'],
        labelsTags: const [],
        isArabic: true,
      );
      expect(verdict.status, HalalStatus.haram);
      expect(verdict.haramReason, contains('الكحول'));
    });

    test('allows gelatin when product carries certified Halal label', () {
      final verdict = HalalAnalyzer.evaluate(
        ingredients: ['Sugar', 'Gelatin', 'Citric acid'],
        labelsTags: const ['en:halal'],
        isArabic: false,
      );
      expect(verdict.status, HalalStatus.halal);
    });
  });
}
