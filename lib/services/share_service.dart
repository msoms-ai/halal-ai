import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/scan_result.dart';

/// Captures the product information card (with product image) as an image
/// and shares it to WhatsApp or the system share sheet.
class ShareService {
  ShareService._();

  static Future<void> shareResultCardToWhatsApp({
    required GlobalKey cardKey,
    required ScanResult result,
    required bool isArabic,
  }) async {
    final summaryText = _buildSummaryText(result, isArabic);

    try {
      final boundary = cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final tempDir = await getTemporaryDirectory();
          final filePath = p.join(
            tempDir.path,
            'halal_card_${DateTime.now().millisecondsSinceEpoch}.png',
          );
          final file = File(filePath);
          await file.writeAsBytes(byteData.buffer.asUint8List());

          await Share.shareXFiles(
            [XFile(file.path)],
            text: summaryText,
            subject: result.productName,
          );
          return;
        }
      }
    } catch (_) {
      // Fall back to WhatsApp deep link / text share.
    }

    final whatsappUri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(summaryText)}',
    );
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    } else {
      await Share.share(summaryText);
    }
  }

  static String _buildSummaryText(ScanResult result, bool isArabic) {
    final verdict = result.isHalal
        ? (isArabic ? '✅ حلال (Halal)' : '✅ Halal')
        : (isArabic ? '❌ حرام (Haram)' : '❌ Haram');

    final priceLine = result.averagePrice != null
        ? '${result.averagePrice!.toStringAsFixed(2)} ${result.currencyCode}'
            '${result.priceInAed != null ? ' (~${result.priceInAed!.toStringAsFixed(2)} AED)' : ''}'
        : (isArabic ? 'غير متوفر' : 'N/A');

    final buffer = StringBuffer()
      ..writeln(isArabic ? 'حلال أم لا! | Halal or Not!' : 'Halal or Not! | حلال أم لا!')
      ..writeln('${result.productName}${result.brand != null ? ' (${result.brand})' : ''}')
      ..writeln('$verdict')
      ..writeln('${isArabic ? 'متوسط السعر:' : 'Avg Price:'} $priceLine');

    if (!result.isHalal &&
        result.haramReason != null &&
        result.haramReason!.isNotEmpty) {
      buffer.writeln(
        '${isArabic ? 'سبب التحريم:' : 'Reason:'} ${result.haramReason}',
      );
    }
    buffer.writeln('msoms.ai');
    return buffer.toString();
  }
}
