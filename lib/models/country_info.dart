/// Supported country metadata for localized product databases, AI context, and currency.
class CountryInfo {
  const CountryInfo({
    required this.isoCode,
    required this.nameEn,
    required this.nameAr,
    required this.currencyCode,
    required this.currencySymbol,
    required this.flag,
    this.openFoodFactsSubdomain = 'world',
  });

  final String isoCode;
  final String nameEn;
  final String nameAr;
  final String currencyCode;
  final String currencySymbol;
  final String flag;
  final String openFoodFactsSubdomain;

  String displayName(bool isArabic) => isArabic ? nameAr : nameEn;

  static const List<CountryInfo> supportedCountries = [
    CountryInfo(
      isoCode: 'AE',
      nameEn: 'United Arab Emirates',
      nameAr: 'الإمارات العربية المتحدة',
      currencyCode: 'AED',
      currencySymbol: 'د.إ',
      flag: '🇦🇪',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'SA',
      nameEn: 'Saudi Arabia',
      nameAr: 'المملكة العربية السعودية',
      currencyCode: 'SAR',
      currencySymbol: 'ر.س',
      flag: '🇸🇦',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'US',
      nameEn: 'United States',
      nameAr: 'الولايات المتحدة الأمريكية',
      currencyCode: 'USD',
      currencySymbol: '\$',
      flag: '🇺🇸',
      openFoodFactsSubdomain: 'us',
    ),
    CountryInfo(
      isoCode: 'GB',
      nameEn: 'United Kingdom',
      nameAr: 'المملكة المتحدة',
      currencyCode: 'GBP',
      currencySymbol: '£',
      flag: '🇬🇧',
      openFoodFactsSubdomain: 'uk',
    ),
    CountryInfo(
      isoCode: 'EG',
      nameEn: 'Egypt',
      nameAr: 'مصر',
      currencyCode: 'EGP',
      currencySymbol: 'ج.م',
      flag: '🇪🇬',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'KW',
      nameEn: 'Kuwait',
      nameAr: 'الكويت',
      currencyCode: 'KWD',
      currencySymbol: 'د.ك',
      flag: '🇰🇼',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'QA',
      nameEn: 'Qatar',
      nameAr: 'قطر',
      currencyCode: 'QAR',
      currencySymbol: 'ر.ق',
      flag: '🇶🇦',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'BH',
      nameEn: 'Bahrain',
      nameAr: 'البحرين',
      currencyCode: 'BHD',
      currencySymbol: 'د.ب',
      flag: '🇧🇭',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'OM',
      nameEn: 'Oman',
      nameAr: 'عُمان',
      currencyCode: 'OMR',
      currencySymbol: 'ر.ع',
      flag: '🇴🇲',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'JO',
      nameEn: 'Jordan',
      nameAr: 'الأردن',
      currencyCode: 'JOD',
      currencySymbol: 'د.أ',
      flag: '🇯🇴',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'TR',
      nameEn: 'Turkey',
      nameAr: 'تركيا',
      currencyCode: 'TRY',
      currencySymbol: '₺',
      flag: '🇹🇷',
      openFoodFactsSubdomain: 'tr',
    ),
    CountryInfo(
      isoCode: 'MY',
      nameEn: 'Malaysia',
      nameAr: 'ماليزيا',
      currencyCode: 'MYR',
      currencySymbol: 'RM',
      flag: '🇲🇾',
      openFoodFactsSubdomain: 'world',
    ),
    CountryInfo(
      isoCode: 'ID',
      nameEn: 'Indonesia',
      nameAr: 'إندونيسيا',
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      flag: '🇮🇩',
      openFoodFactsSubdomain: 'id',
    ),
    CountryInfo(
      isoCode: 'FR',
      nameEn: 'France',
      nameAr: 'فرنسا',
      currencyCode: 'EUR',
      currencySymbol: '€',
      flag: '🇫🇷',
      openFoodFactsSubdomain: 'fr',
    ),
    CountryInfo(
      isoCode: 'DE',
      nameEn: 'Germany',
      nameAr: 'ألمانيا',
      currencyCode: 'EUR',
      currencySymbol: '€',
      flag: '🇩🇪',
      openFoodFactsSubdomain: 'de',
    ),
    CountryInfo(
      isoCode: 'CA',
      nameEn: 'Canada',
      nameAr: 'كندا',
      currencyCode: 'CAD',
      currencySymbol: 'CA\$',
      flag: '🇨🇦',
      openFoodFactsSubdomain: 'ca',
    ),
    CountryInfo(
      isoCode: 'AU',
      nameEn: 'Australia',
      nameAr: 'أستراليا',
      currencyCode: 'AUD',
      currencySymbol: 'A\$',
      flag: '🇦🇺',
      openFoodFactsSubdomain: 'au',
    ),
    CountryInfo(
      isoCode: 'IN',
      nameEn: 'India',
      nameAr: 'الهند',
      currencyCode: 'INR',
      currencySymbol: '₹',
      flag: '🇮🇳',
      openFoodFactsSubdomain: 'in',
    ),
    CountryInfo(
      isoCode: 'PK',
      nameEn: 'Pakistan',
      nameAr: 'باكستان',
      currencyCode: 'PKR',
      currencySymbol: 'Rs',
      flag: '🇵🇰',
      openFoodFactsSubdomain: 'world',
    ),
  ];

  static CountryInfo byIsoCode(String? code) {
    if (code == null || code.isEmpty) return supportedCountries.first;
    final upper = code.toUpperCase();
    return supportedCountries.firstWhere(
      (c) => c.isoCode == upper,
      orElse: () => supportedCountries.first,
    );
  }
}
