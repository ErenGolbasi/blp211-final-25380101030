// Ana sayfa sekmesi: karşılama ve tarama düğmeleri.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import '../widgets/notice_dialog.dart';
import '../services/barcode_reader.dart';
import 'dev_analyze_screen.dart';
import 'dev_curve_screen.dart';
import '../services/label_reader.dart';
import 'label_scan_screen.dart';
import 'product_lookup_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _busy = false;

  // Fotoğraf çek, okut; hata olursa mesaj, İçindekiler yoksa pencere göster.
  Future<void> _scanLabel() async {
    setState(() => _busy = true);
    ScanEnd? end;
    try {
      final path = await LabelReader.instance.takePhoto(context);
      if (!mounted) {
        // Sayfa kapanmışsa fotoğrafı cihazda bırakma.
        if (path != null) {
          final file = File(path);
          if (file.existsSync()) file.deleteSync();
        }
        return;
      }
      if (path != null) {
        end = await Navigator.of(context).push<ScanEnd>(
          MaterialPageRoute(builder: (_) => LabelScanScreen(photoPath: path)),
        );
      }
    } catch (_) {
      end = ScanEnd.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == ScanEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end == ScanEnd.noIngredients) {
      final retake = await showDialog<bool>(
        context: context,
        builder: (context) => NoticeDialog(
          icon: Icons.document_scanner_outlined,
          title: AppStrings.noIngredientsTitle,
          messages: const [AppStrings.noIngredientsBody],
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.retake),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.close),
            ),
          ],
        ),
      );
      if (retake == true && mounted) _scanLabel();
    }
  }

  // Barkod oku, ürünü ara; hata olursa mesaj, ürün ya da internet yoksa pencere göster.
  Future<void> _scanBarcode() async {
    setState(() => _busy = true);
    String? barcode;
    LookupEnd? end;
    try {
      barcode = await BarcodeReader.instance.scan(context);
      if (!mounted) return;
      if (barcode != null) end = await _lookUp(barcode);
    } catch (_) {
      end = LookupEnd.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == LookupEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end == LookupEnd.notFound || end == LookupEnd.offline) {
      await _showLookupProblem(barcode!, offline: end == LookupEnd.offline);
    }
  }

  Future<LookupEnd?> _lookUp(String barcode) {
    return Navigator.of(context).push<LookupEnd>(
      MaterialPageRoute(builder: (_) => ProductLookupScreen(barcode: barcode)),
    );
  }

  // Aynı barkodu yeniden sorar (internet açıldıktan sonra).
  Future<void> _retryLookUp(String barcode) async {
    setState(() => _busy = true);
    final end = await _lookUp(barcode);
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == LookupEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end != null) {
      await _showLookupProblem(barcode, offline: end == LookupEnd.offline);
    }
  }

  // "Ürün bulunamadı" ya da "İnternet yok" penceresi.
  Future<void> _showLookupProblem(
    String barcode, {
    required bool offline,
  }) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: offline ? Icons.wifi_off : Icons.search_off,
        title: offline ? AppStrings.offlineTitle : AppStrings.productNotFound,
        messages: offline
            // K5: internet kapalıyken de "Ürün bulunamadı…" yazısı görünür.
            ? const [AppStrings.productNotFound, AppStrings.offlineHint]
            : const [AppStrings.notFoundHint],
        actions: [
          FilledButton.icon(
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text(AppStrings.scanTheLabel),
            onPressed: () => Navigator.of(context).pop('label'),
          ),
          if (offline) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text(AppStrings.retry),
              onPressed: () => Navigator.of(context).pop('retry'),
            ),
          ],
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.close),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'label') _scanLabel();
    if (choice == 'retry') _retryLookUp(barcode);
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthService.instance.currentUser?.username ?? '';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.hello(name),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text(AppStrings.scanLabel),
            onPressed: _busy ? null : _scanLabel,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text(AppStrings.scanBarcode),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _busy ? null : _scanBarcode,
          ),
          // Yalnızca debug sürümünde görünür.
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.science_outlined),
              label: const Text(AppStrings.devTryText),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DevAnalyzeScreen()),
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.wine_bar_outlined),
              label: const Text(AppStrings.devCurve),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DevCurveScreen()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
