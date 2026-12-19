import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../models/country_info.dart';
import '../models/scan_result.dart';
import '../providers/app_provider.dart';
import '../services/share_service.dart';

/// Displays the Halal/Haram verdict, product details, ingredients,
/// local price + UAE AED conversion, Haram reason (if any), and WhatsApp share.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.result});

  final ScanResult result;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final GlobalKey _shareCardKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _handleShareToWhatsApp() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final isArabic = context.read<AppProvider>().isArabic;
    try {
      await ShareService.shareResultCardToWhatsApp(
        cardKey: _shareCardKey,
        result: widget.result,
        isArabic: isArabic,
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = l10n.isArabic;
    final result = widget.result;
    final country = CountryInfo.byIsoCode(result.countryCode);
    final isHalal = result.isHalal;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final statusColor = isHalal ? AppTheme.halalGreen : AppTheme.haramRed;
    final statusBg = isHalal
        ? (isDark ? const Color(0xFF0E2E1C) : AppTheme.halalGreenBg)
        : (isDark ? const Color(0xFF331414) : AppTheme.haramRedBg);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resultTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Capturable Information Card for WhatsApp Sharing
            RepaintBoundary(
              key: _shareCardKey,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Middle-top Halal Check / Haram Cross Icon
                    Card(
                      color: statusBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: statusColor.withOpacity(0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 22,
                          horizontal: 16,
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: statusColor.withOpacity(0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Icon(
                                isHalal
                                    ? Icons.check_rounded
                                    : Icons.close_rounded,
                                color: Colors.white,
                                size: 48,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isHalal ? l10n.halalLabel : l10n.haramLabel,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              result.productName,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (result.brand != null &&
                                result.brand!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                result.brand!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Product Image (when captured or fetched)
                    if (_hasImage(result))
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          height: 190,
                          width: double.infinity,
                          color: isDark
                              ? AppTheme.darkSurface
                              : Colors.white,
                          child: _buildProductImage(result),
                        ),
                      ),
                    if (_hasImage(result)) const SizedBox(height: 12),

                    // Main Reason if Haram
                    if (!isHalal &&
                        result.haramReason != null &&
                        result.haramReason!.isNotEmpty) ...[
                      Card(
                        color: statusBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: AppTheme.haramRed.withOpacity(0.45),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    color: AppTheme.haramRed,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.haramReasonTitle,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.haramRed,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                result.haramReason!,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Product Description
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionHeader(
                              icon: Icons.description_outlined,
                              title: l10n.productDescription,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              result.description.isNotEmpty
                                  ? result.description
                                  : result.productName,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (result.barcode != null &&
                                    result.barcode!.isNotEmpty)
                                  Chip(
                                    avatar: const Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      '${l10n.barcodeLabel} ${result.barcode}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                Chip(
                                  avatar: Text(country.flag),
                                  label: Text(
                                    country.displayName(isArabic),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    '${l10n.sourceLabel} ${result.source}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Average Price & UAE AED Conversion
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionHeader(
                              icon: Icons.payments_outlined,
                              title: l10n.averagePriceTitle,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _PriceBox(
                                    label: country.displayName(isArabic),
                                    value: result.averagePrice != null
                                        ? '${result.averagePrice!.toStringAsFixed(2)} ${result.currencyCode}'
                                        : l10n.priceUnavailable,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _PriceBox(
                                    label: l10n.priceInAedLabel,
                                    value: result.priceInAed != null
                                        ? '${result.priceInAed!.toStringAsFixed(2)} AED'
                                        : l10n.priceUnavailable,
                                    highlight: true,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Components / Ingredients
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionHeader(
                              icon: Icons.list_alt_rounded,
                              title: l10n.ingredientsTitle,
                            ),
                            const SizedBox(height: 10),
                            if (result.ingredients.isEmpty)
                              Text(
                                l10n.noIngredientsListed,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: Colors.grey),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: result.ingredients
                                    .map(
                                      (ing) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest
                                              .withOpacity(0.55),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          ing,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        '${l10n.appTitle} • ${AppConfig.developerName}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Share to WhatsApp Button
            ElevatedButton.icon(
              onPressed: _isSharing ? null : _handleShareToWhatsApp,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: _isSharing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.share_rounded),
              label: Text(
                _isSharing ? l10n.sharingPreparing : l10n.shareToWhatsapp,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasImage(ScanResult result) {
    return (result.imagePath != null && result.imagePath!.isNotEmpty) ||
        (result.imageUrl != null && result.imageUrl!.isNotEmpty);
  }

  Widget _buildProductImage(ScanResult result) {
    if (result.imagePath != null && result.imagePath!.isNotEmpty) {
      final file = File(result.imagePath!);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.contain);
      }
    }
    if (result.imageUrl != null && result.imageUrl!.isNotEmpty) {
      return Image.network(
        result.imageUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.image_not_supported_outlined,
          size: 48,
          color: Colors.grey,
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryEmerald),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight
            ? AppTheme.primaryEmerald.withOpacity(0.1)
            : Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withOpacity(0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: highlight ? AppTheme.primaryEmerald : null,
                ),
          ),
        ],
      ),
    );
  }
}
