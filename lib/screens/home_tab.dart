// Ana sayfa sekmesi: karşılama ve tarama düğmeleri.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import 'barcode_screen.dart';
import 'dev_analyze_screen.dart';
import 'result_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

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
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ResultScreen(
                  result: sampleResult,
                  reasons: sampleReasons,
                  isSample: true,
                ),
              ),
            ),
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
