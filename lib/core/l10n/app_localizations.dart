import 'package:flutter/material.dart';

/// Bilingual Arabic (primary) & English localization strings.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  bool get isArabic => locale.languageCode == 'ar';

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('ar'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String get appTitle => isArabic ? 'حلال أم لا!' : 'Halal or Not!';
  String get appSubtitle => isArabic ? 'Halal or Not!' : 'حلال أم لا!';
  String get splashTagline => isArabic
      ? 'افحص المنتجات بالباركود أو الذكاء الاصطناعي'
      : 'Verify products via Barcode or Gemini AI';

  // Navigation & Actions
  String get scannerTab => isArabic ? 'الماسح' : 'Scanner';
  String get historyTab => isArabic ? 'السجل' : 'History';
  String get settingsTab => isArabic ? 'الإعدادات' : 'Settings';

  // Scanner Screen
  String get barcodeModeTitle =>
      isArabic ? 'ماسح الباركود' : 'Barcode Scanner';
  String get aiPhotoModeTitle =>
      isArabic ? 'التعرف بالذكاء الاصطناعي' : 'AI Product Recognition';
  String get switchToPhotoMode =>
      isArabic ? 'التبديل إلى تصوير المنتج (AI)' : 'Switch to Full Product Image (AI)';
  String get switchToBarcodeMode =>
      isArabic ? 'التبديل إلى ماسح الباركود' : 'Switch to Barcode Reader';
  String get pointCameraAtBarcode => isArabic
      ? 'وجّه الكاميرا نحو باركود المنتج'
      : 'Point camera at the product barcode';
  String get takeProductPhotoHint => isArabic
      ? 'التقط صورة واضحة للمنتج ومكوناته'
      : 'Take a clear photo of the product & ingredients';
  String get captureProductPhoto =>
      isArabic ? 'التقاط صورة المنتج' : 'Capture Product Photo';
  String get chooseFromGallery =>
      isArabic ? 'اختيار من المعرض' : 'Choose from Gallery';
  String get enterBarcodeManually =>
      isArabic ? 'إدخال الباركود يدوياً' : 'Enter Barcode Manually';
  String get barcodeHint =>
      isArabic ? 'مثال: 6291003000123' : 'e.g. 049000042566';
  String get scanNow => isArabic ? 'فحص' : 'Scan';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get analyzingProduct =>
      isArabic ? 'جارٍ تحليل المنتج...' : 'Analyzing product...';
  String get scanningCountryLabel =>
      isArabic ? 'الدولة المعتمدة:' : 'Active Country:';

  // Results Screen
  String get resultTitle => isArabic ? 'نتيجة الفحص' : 'Scan Result';
  String get halalLabel => isArabic ? 'حلال' : 'Halal';
  String get haramLabel => isArabic ? 'حرام' : 'Haram';
  String get productDescription =>
      isArabic ? 'وصف المنتج' : 'Product Description';
  String get ingredientsTitle =>
      isArabic ? 'المكونات والعناصر' : 'Components & Ingredients';
  String get noIngredientsListed => isArabic
      ? 'لم تتوفر قائمة مكونات مفصلة'
      : 'No detailed ingredients list available';
  String get averagePriceTitle =>
      isArabic ? 'متوسط السعر في الدولة' : 'Average Local Price';
  String get priceInAedLabel =>
      isArabic ? 'المعادل بالدرهم الإماراتي' : 'Equivalent in UAE AED';
  String get priceUnavailable =>
      isArabic ? 'غير متوفر' : 'Unavailable';
  String get haramReasonTitle =>
      isArabic ? 'السبب الرئيسي للتحريم' : 'Main Reason It Is Haram';
  String get shareToWhatsapp =>
      isArabic ? 'مشاركة البطاقة عبر واتساب' : 'Share Card to WhatsApp';
  String get sharingPreparing =>
      isArabic ? 'جارٍ تجهيز بطاقة المشاركة...' : 'Preparing share card...';
  String get sourceLabel => isArabic ? 'المصدر:' : 'Source:';
  String get barcodeLabel => isArabic ? 'الباركود:' : 'Barcode:';

  // Errors (Unrecognized / Not Saved)
  String get productNotRecognizedTitle =>
      isArabic ? 'تعذّر التعرف على المنتج' : 'Product Not Recognized';
  String get productNotRecognizedBody => isArabic
      ? 'لم نتمكن من العثور على بيانات موثوقة لهذا المنتج، ولذلك لم يتم حفظه في السجل. جرّب تصوير المنتج بالكامل باستخدام الذكاء الاصطناعي.'
      : 'Could not find reliable product details. This scan was discarded and not saved to history. Try taking a full product photo with AI.';
  String get missingApiKeyError => isArabic
      ? 'يرجى إضافة مفتاح Gemini API في الإعدادات لتفعيل التعرف الذكي بالصور.'
      : 'Please add your Gemini API key in Settings to enable AI image recognition.';
  String get tryAgain => isArabic ? 'حاول مجدداً' : 'Try Again';

  // History Screen
  String get historyTitle => isArabic ? 'سجل الفحوصات' : 'Scan History';
  String get historyEmptyTitle =>
      isArabic ? 'لا توجد فحوصات محفوظة بعد' : 'No Saved Scans Yet';
  String get historyEmptySubtitle => isArabic
      ? 'المنتجات التي يتم التعرف عليها بنجاح ستظهر هنا تلقائياً'
      : 'Successfully recognized products will appear here automatically';
  String get deleteConfirmTitle =>
      isArabic ? 'حذف العنصر' : 'Delete Item';
  String get deleteConfirmBody => isArabic
      ? 'هل تريد حذف هذا الفحص من السجل؟'
      : 'Remove this scanned item from history?';
  String get clearAllHistory =>
      isArabic ? 'مسح السجل بالكامل' : 'Clear All History';
  String get clearAllConfirmBody => isArabic
      ? 'سيتم حذف جميع الفحوصات المحفوظة نهائياً.'
      : 'All saved scan history will be permanently deleted.';
  String get deleteAction => isArabic ? 'حذف' : 'Delete';
  String get viewAction => isArabic ? 'عرض' : 'View';
  String get shareAction => isArabic ? 'مشاركة' : 'Share';

  // Settings Screen
  String get settingsTitle => isArabic ? 'الإعدادات' : 'Settings';
  String get appearanceSection =>
      isArabic ? 'المظهر واللغة' : 'Appearance & Language';
  String get languageLabel => isArabic ? 'اللغة' : 'Language';
  String get arabicLanguage => 'العربية';
  String get englishLanguage => 'English';
  String get darkThemeLabel => isArabic ? 'الوضع الداكن' : 'Dark Theme';
  String get lightThemeLabel => isArabic ? 'الوضع الفاتح' : 'Light Theme';
  String get locationSection =>
      isArabic ? 'الموقع والدولة' : 'Country & Location';
  String get locationExplanation => isArabic
      ? 'تساعد الدولة المحددة التطبيق والذكاء الاصطناعي على استخدام مكتبات المنتجات والأسعار المحلية المناسبة (مثل أمريكا أو الإمارات).'
      : 'Your selected country guides the AI and product libraries to use local product databases and pricing (e.g. USA or UAE).';
  String get autoDetectCountry =>
      isArabic ? 'تحديد الموقع تلقائياً' : 'Auto Detect Location';
  String get detectingLocation =>
      isArabic ? 'جارٍ تحديد الدولة...' : 'Detecting country...';
  String get selectCountryLabel =>
      isArabic ? 'اختر الدولة الحالية' : 'Select Current Country';
  String get locationDetectedSuccess =>
      isArabic ? 'تم تحديد الدولة بنجاح:' : 'Detected country:';
  String get locationDetectFailed => isArabic
      ? 'تعذّر تحديد الموقع تلقائياً. يرجى اختيار الدولة يدوياً.'
      : 'Could not auto-detect location. Please select your country manually.';
  String get aiConfigSection =>
      isArabic ? 'إعدادات Gemini AI' : 'Gemini AI Configuration';
  String get apiKeyLabel =>
      isArabic ? 'مفتاح Gemini API' : 'Gemini API Key';
  String get apiKeyHint =>
      isArabic ? 'أدخل مفتاح API الخاص بك هنا' : 'Paste your Gemini API key here';
  String get modelLabel =>
      isArabic ? 'طراز الذكاء الاصطناعي' : 'Gemini Model';
  String get saveSettings => isArabic ? 'حفظ' : 'Save';
  String get settingsSaved =>
      isArabic ? 'تم حفظ الإعدادات' : 'Settings saved';
  String get aboutDeveloperSection =>
      isArabic ? 'عن المطوّر' : 'Developer';
  String get developedBy =>
      isArabic ? 'تطوير' : 'Developed by';
  String get visitWebsite =>
      isArabic ? 'زيارة الموقع' : 'Visit Website';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ar' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
