// Barkod sayfası: kamera yerine yer tutucu kutu ve örnek barkod düğmesi.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import 'result_screen.dart';

class BarcodeScreen extends StatelessWidget {
  const BarcodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.barcodeTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.purpleLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(AppStrings.barcodePlaceholder),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              // pushReplacement: Sonuçtan geri gidince Barkod'a değil Ana sayfaya dönülür.
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const ResultScreen(
                    result: sampleResult,
                    reasons: sampleReasons,
                    isSample: true,
                  ),
                ),
              ),
              child: const Text(AppStrings.readSampleBarcode),
            ),
          ],
        ),
      ),
    );
  }
}
