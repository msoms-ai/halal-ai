# حلال أم لا! | Halal or Not!

Cross-platform Flutter mobile application (Android & iOS) to verify whether food and consumer products are **Halal** or **Haram** using **Open Food Facts** barcode lookup and **Google Gemini AI** product image recognition.

## Features
- **Bilingual (Arabic Primary + English)** with full RTL/LTR support and Light/Dark Material 3 themes.
- **Animated Splash Screen** with bilingual title motion.
- **Dual-Mode Scanner**:
  - Live Barcode Reader (`mobile_scanner`) + manual barcode entry.
  - Full Product Image AI Recognition (`image_picker` + Gemini Vision).
- **Rich Results Page**:
  - Green Halal check mark or Red Haram cross mark.
  - Product description, ingredients, average local price + **UAE AED** conversion, and Haram reason.
  - **Share Card to WhatsApp** (renders the information card with product image).
- **Local History (`sqflite`)**: Saves only successful scans; unsuccessful scans are discarded and not saved.
- **Settings**: Language, Light/Dark theme, Country selector + **Auto Detect Location**, Gemini API Key & Model configuration, and developer link (`https://msoms.ai`).

## Setup & Running
1. Ensure Flutter SDK (`>=3.24.0`) is installed.
2. Fetch dependencies and generate platform runner files if needed:
   ```bash
   flutter create . --platforms=android,ios
   flutter pub get
   ```
3. Run the app (optionally passing your Gemini API key at build time, or enter it inside **Settings**):
   ```bash
   flutter run --dart-define=GEMINI_API_KEY=YOUR_API_KEY
   ```
4. Run unit tests:
   ```bash
   flutter test
   ```
