// Ana sayfa sekmesi: karşılama ve tarama düğmeleri.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import 'barcode_screen.dart';
import 'dev_analyze_screen.dart';
import '../services/label_reader.dart';
import 'label_scan_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _busy = false;

  // Fotoğraf çek, okut; hata olursa mesaj göster.
  Future<void> _scanLabel() async {
    setState(() => _busy = true);
    var failed = false;
    try {
      final path = await LabelReader.instance.takePhoto();
      if (!mounted) return;
      if (path != null) {
        final ok = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => LabelScanScreen(photoPath: path)),
        );
        failed = ok == false;
      }
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (failed) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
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
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const BarcodeScreen())),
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
