// Paylaşılan resimli kart ve gönderilmeden önceki önizleme penceresi.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../models/scan_record.dart';
import '../services/result_sharer.dart';
import 'record_style.dart';

String _shareTitle(ResultStatus status) => switch (status) {
  ResultStatus.safe => AppStrings.shareSafe,
  ResultStatus.caution => AppStrings.shareCaution,
  ResultStatus.danger => AppStrings.shareDanger,
};

/// Kart alıcıya "size uygun değil" demez; ürünü anlatır.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.record});

  final ScanRecord record;

  static const double width = 360;
  static const int _maxReasons = 6;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(record.status, AppColors.night);
    final name = record.productName;
    final reasons = record.reasons;
    final hidden = reasons.length - _maxReasons;
    final small = TextStyle(color: AppColors.night.textSoft, fontSize: 12);
    // Telefonun yazı büyütme ayarı gönderilen resmi bozmasın.
    return MediaQuery.withNoTextScaling(
      // Seçilen yazı tipi ne olursa olsun kart hep aynı görünür.
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Roboto'),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.night.scan.last, AppColors.night.background],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.appName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.night.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.night.card,
                    border: Border.all(color: color, width: 6),
                  ),
                  child: Icon(
                    switch (record.status) {
                      ResultStatus.safe => Icons.check_rounded,
                      ResultStatus.caution => Icons.priority_high_rounded,
                      ResultStatus.danger => Icons.close_rounded,
                    },
                    size: 48,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (name != null)
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.night.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Text(
                _shareTitle(record.status),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              for (final reason in reasons.take(_maxReasons))
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.night.glass,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.night.border),
                  ),
                  child: Text(
                    // "Listeniz" karşıdakinin listesi sanılmasın.
                    reason.replaceAll(
                      AppStrings.ownItemReason,
                      AppStrings.shareOwnItem,
                    ),
                    style: TextStyle(color: AppColors.night.text, fontSize: 14),
                  ),
                ),
              if (hidden > 0)
                Text(
                  AppStrings.shareMore(hidden),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.night.textSoft),
                ),
              const SizedBox(height: 12),
              Text(
                AppStrings.shareCheck,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.night.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.shareNote,
                textAlign: TextAlign.center,
                style: small,
              ),
              for (final note in record.footnotes)
                Text(note, textAlign: TextAlign.center, style: small),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartı önizletir; "Paylaş"a basılınca resme çevirip gönderir.
/// Gönderilemezse false döner.
class ShareSheet extends StatefulWidget {
  const ShareSheet({super.key, required this.record});

  final ScanRecord record;

  @override
  State<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<ShareSheet> {
  final GlobalKey _card = GlobalKey();
  bool _busy = false;

  Future<Uint8List> _picture() async {
    final box =
        _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // 3 kat: 1080 piksel genişlik, mesajlaşma uygulamalarında net görünür.
    final image = await box.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    var sent = true;
    try {
      await ResultSharer.instance.share(
        await _picture(),
        AppStrings.shareMessage(
          widget.record.productName,
          _shareTitle(widget.record.status),
        ),
      );
    } catch (_) {
      sent = false;
    }
    if (mounted) Navigator.of(context).pop(sent);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.shareTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            // Uzun kart kaydırılır; resme her zaman tamamı girer.
            Flexible(
              child: SingleChildScrollView(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _card,
                      child: ShareCard(record: widget.record),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.lock_outline, color: context.colors.caution),
                const SizedBox(width: 12),
                const Expanded(child: Text(AppStrings.sharePrivacy)),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.share_outlined),
              label: const Text(AppStrings.share),
              onPressed: _busy ? null : _share,
            ),
          ],
        ),
      ),
    );
  }
}
