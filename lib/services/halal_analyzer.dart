import '../models/scan_result.dart';

class HalalVerdict {
  const HalalVerdict({
    required this.status,
    this.haramReason,
  });

  final HalalStatus status;
  final String? haramReason;
}

/// Rule-based Halal/Haram ingredient analyzer used as a fast check and
/// offline/no-API-key fallback for Open Food Facts barcode results.
class HalalAnalyzer {
  HalalAnalyzer._();

  static final List<_HaramRule> _haramRules = [
    _HaramRule(
      keywords: [
        'pork',
        'porcine',
        'lard',
        'bacon',
        'ham',
        'prosciutto',
        'pancetta',
        'خنزير',
        'شحم الخنزير',
      ],
      reasonEn: 'Contains pork or pork-derived ingredients.',
      reasonAr: 'يحتوي على لحم الخنزير أو مشتقاته.',
    ),
    _HaramRule(
      keywords: [
        'alcohol',
        'ethanol',
        'ethyl alcohol',
        'wine',
        'beer',
        'rum',
        'vodka',
        'whisky',
        'whiskey',
        'brandy',
        'champagne',
        'liquor',
        'mirin',
        'كحول',
        'إيثانول',
        'نبيذ',
        'خمر',
      ],
      reasonEn: 'Contains alcohol or alcoholic beverage ingredients.',
      reasonAr: 'يحتوي على الكحول أو مشتقات الخمور.',
    ),
    _HaramRule(
      keywords: [
        'carmine',
        'cochineal',
        'e120',
        'كارمين',
      ],
      reasonEn: 'Contains Carmine (E120), an insect-derived red colorant.',
      reasonAr: 'يحتوي على صبغة الكارمين (E120) المستخلصة من الحشرات.',
    ),
    _HaramRule(
      keywords: [
        'pork gelatin',
        'porcine gelatin',
        'gelatin',
        'gelatine',
        'e441',
        'جيلاتين',
      ],
      reasonEn:
          'Contains gelatin (E441) without verified Halal certification (commonly pork-derived).',
      reasonAr:
          'يحتوي على الجيلاتين (E441) غير الموثق كمصدر حلال (غالباً مشتق من الخنزير).',
    ),
    _HaramRule(
      keywords: [
        'l-cysteine',
        'e920',
        'pepsin',
        'blood',
        'plasma',
      ],
      reasonEn: 'Contains animal/unverified derivatives (e.g. E920, pepsin, or blood).',
      reasonAr: 'يحتوي على مشتقات حيوانية غير مباحة أو مشبوهة (مثل E920 أو البيبسين).',
    ),
  ];

  static HalalVerdict evaluate({
    required List<String> ingredients,
    required List<String> labelsTags,
    required bool isArabic,
  }) {
    final normalizedLabels = labelsTags.map((e) => e.toLowerCase()).toList();
    final hasHalalLabel = normalizedLabels.any(
      (tag) => tag.contains('halal'),
    );

    final combinedIngredients = ingredients.join(' , ').toLowerCase();

    for (final rule in _haramRules) {
      for (final keyword in rule.keywords) {
        final pattern = RegExp(
          '(^|[^a-z0-9])${RegExp.escape(keyword)}([^a-z0-9]|\$)',
          caseSensitive: false,
        );
        if (pattern.hasMatch(combinedIngredients)) {
          // If explicitly certified Halal and only generic "gelatin" matched, allow Halal.
          if (hasHalalLabel &&
              (keyword == 'gelatin' || keyword == 'gelatine' || keyword == 'e441' || keyword == 'جيلاتين')) {
            continue;
          }
          return HalalVerdict(
            status: HalalStatus.haram,
            haramReason: isArabic ? rule.reasonAr : rule.reasonEn,
          );
        }
      }
    }

    return const HalalVerdict(status: HalalStatus.halal);
  }
}

class _HaramRule {
  const _HaramRule({
    required this.keywords,
    required this.reasonEn,
    required this.reasonAr,
  });

  final List<String> keywords;
  final String reasonEn;
  final String reasonAr;
}
