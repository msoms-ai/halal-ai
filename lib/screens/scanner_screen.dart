import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_result.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
import '../services/product_recognition_service.dart';
import 'result_screen.dart';

/// Main page with centered title at top, barcode scanner in the middle,
/// and a toggle button directly below to switch to Full Product Image (Gemini AI).
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final ImagePicker _imagePicker = ImagePicker();
  final ProductRecognitionService _recognitionService =
      ProductRecognitionService();

  bool _isPhotoAiMode = false;
  bool _isProcessing = false;
  bool _torchEnabled = false;
  String? _lastScannedCode;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isPhotoAiMode = !_isPhotoAiMode;
      _lastScannedCode = null;
    });
  }

  Future<void> _retryCamera() async {
    try {
      await _scannerController.stop();
    } catch (_) {}
    if (!mounted || _isPhotoAiMode) return;
    try {
      await _scannerController.start();
    } catch (_) {}
  }

  Future<void> _onBarcodeDetect(BarcodeCapture capture) async {
    if (_isProcessing || _isPhotoAiMode) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.trim().isEmpty) return;
    if (code == _lastScannedCode) return;

    _lastScannedCode = code;
    await _processBarcode(code);
  }

  Future<void> _processBarcode(String barcode) async {
    setState(() => _isProcessing = true);
    await _scannerController.stop();

    final provider = context.read<AppProvider>();
    try {
      final result = await _recognitionService.recognizeByBarcode(
        barcode: barcode,
        country: provider.country,
        isArabic: provider.isArabic,
        geminiApiKey: provider.geminiApiKey,
        geminiModel: provider.geminiModel,
      );

      if (!mounted) return;
      if (result == null) {
        // Non-successful scan: NOT saved to DB.
        await _showUnrecognizedDialog();
      } else {
        final saved = await provider.addSuccessfulScan(result);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(result: saved),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _lastScannedCode = null;
        });
        if (!_isPhotoAiMode) {
          _scannerController.start();
        }
      }
    }
  }

  Future<void> _captureOrPickImage(ImageSource source) async {
    if (_isProcessing) return;
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return;

    setState(() => _isProcessing = true);
    final provider = context.read<AppProvider>();
    final l10n = AppLocalizations.of(context);

    try {
      final result = await _recognitionService.recognizeByImage(
        tempImageFile: File(picked.path),
        country: provider.country,
        isArabic: provider.isArabic,
        geminiApiKey: provider.geminiApiKey,
        geminiModel: provider.geminiModel,
      );

      if (!mounted) return;
      if (result == null) {
        // Non-successful scan: temp image deleted & NOT saved to DB.
        await _showUnrecognizedDialog();
      } else {
        final saved = await provider.addSuccessfulScan(result);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(result: saved),
          ),
        );
      }
    } on MissingApiKeyException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.missingApiKeyError),
          action: SnackBarAction(
            label: l10n.settingsTab,
            onPressed: widget.onOpenSettings,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _showManualBarcodeDialog() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.enterBarcodeManually),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.barcodeHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(l10n.scanNow),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code != null && code.isNotEmpty) {
      await _processBarcode(code);
    }
  }

  Future<void> _showUnrecognizedDialog() async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.search_off_rounded,
          color: AppTheme.haramRed,
          size: 40,
        ),
        title: Text(l10n.productNotRecognizedTitle),
        content: Text(l10n.productNotRecognizedBody),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.tryAgain),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final isDark = provider.isDarkMode;

    return SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
            child: Column(
              children: [
                // Top Bar with Quick Language & Theme Switches + Centered Title
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: provider.toggleLanguage,
                      tooltip: l10n.languageLabel,
                      icon: Text(
                        provider.isArabic ? 'EN' : 'ع',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            l10n.appTitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            l10n.appSubtitle,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppTheme.primaryEmerald),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: provider.toggleTheme,
                      tooltip: isDark
                          ? l10n.lightThemeLabel
                          : l10n.darkThemeLabel,
                      icon: Icon(
                        isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Active Country Chip
                ActionChip(
                  avatar: Text(provider.country.flag),
                  label: Text(
                    '${l10n.scanningCountryLabel} ${provider.country.displayName(provider.isArabic)}',
                  ),
                  onPressed: widget.onOpenSettings,
                ),

                const SizedBox(height: 14),

                // Middle of Screen: Barcode Scanner OR Full Product Image (AI)
                Expanded(
                  child: _isPhotoAiMode
                      ? _buildAiPhotoCard(l10n)
                      : _buildBarcodeScannerCard(l10n),
                ),

                const SizedBox(height: 14),

                // Button Below Scanner to Switch Mode
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isProcessing ? null : _toggleMode,
                    icon: Icon(
                      _isPhotoAiMode
                          ? Icons.qr_code_scanner_rounded
                          : Icons.auto_awesome_rounded,
                    ),
                    label: Text(
                      _isPhotoAiMode
                          ? l10n.switchToBarcodeMode
                          : l10n.switchToPhotoMode,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          l10n.analyzingProduct,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBarcodeScannerCard(AppLocalizations l10n) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onBarcodeDetect,
            errorBuilder: (context, error) {
              return Container(
                color: Colors.black87,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_off_rounded,
                        color: Colors.white70,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.isArabic
                            ? 'تعذّر تشغيل الكاميرا'
                            : 'Camera unavailable',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        error.errorDetails?.message ?? error.errorCode.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: _retryCamera,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l10n.tryAgain),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Scan Frame Overlay
          Center(
            child: Container(
              width: 240,
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.primaryEmerald,
                  width: 3,
                ),
              ),
            ),
          ),
          // Top Hint & Controls
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    l10n.barcodeModeTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() => _torchEnabled = !_torchEnabled);
                    _scannerController.toggleTorch();
                  },
                  icon: Icon(
                    _torchEnabled
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                  ),
                ),
              ],
            ),
          ),
          // Bottom Hint & Manual Entry
          Positioned(
            bottom: 14,
            left: 14,
            right: 14,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    l10n.pointCameraAtBarcode,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.9),
                    foregroundColor: AppTheme.primaryDarkEmerald,
                  ),
                  onPressed: _showManualBarcodeDialog,
                  icon: const Icon(Icons.keyboard_rounded, size: 18),
                  label: Text(l10n.enterBarcodeManually),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiPhotoCard(AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 46,
                color: AppTheme.primaryEmerald,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.aiPhotoModeTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.takeProductPhotoHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _captureOrPickImage(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_rounded),
                label: Text(l10n.captureProductPhoto),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _captureOrPickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(l10n.chooseFromGallery),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
