// Ana sayfa sekmesi: karşılama ve tarama düğmeleri.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import '../services/barcode_reader.dart';
import 'dev_analyze_screen.dart';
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
        builder: (context) => AlertDialog(
          title: const Text(AppStrings.noIngredientsTitle),
          content: const Text(AppStrings.noIngredientsBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.close),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.retake),
            ),
          ],
        ),
      );
      if (retake == true && mounted) _scanLabel();
    }
  }

  // Barkod oku, ürünü ara; hata olursa mesaj, ürün yoksa pencere göster.
  Future<void> _scanBarcode() async {
    setState(() => _busy = true);
    LookupEnd? end;
    try {
      final barcode = await BarcodeReader.instance.scan(context);
      if (!mounted) return;
      if (barcode != null) {
        end = await Navigator.of(context).push<LookupEnd>(
          MaterialPageRoute(
            builder: (_) => ProductLookupScreen(barcode: barcode),
          ),
        );
      }
    } catch (_) {
      end = LookupEnd.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == LookupEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end == LookupEnd.notFound) {
      final takeLabel = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(AppStrings.productNotFound),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.close),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.scanTheLabel),
            ),
          ],
        ),
      );
      if (takeLabel == true && mounted) _scanLabel();
    }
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
          ],
        ],
      ),
    );
  }
}
