// Sonuç sayfası: analiz sonucunu kart olarak ve neden satırlarıyla gösterir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/analysis.dart';
import '../services/result_text.dart';
import '../widgets/free_claims.dart';
import '../widgets/result_card.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.result,
    required this.reasons,
    this.productName,
    this.footnotes = const [],
  });

  final AnalysisResult result;
  final List<String> reasons;

  /// Barkodla bulunan ürünün adı; etiket taramasında yoktur.
  final String? productName;

  /// Kaynak ve çeviri notları; her biri ayrı satır.
  final List<String> footnotes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.resultTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (productName != null) ...[
            Text(productName!, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
          ],
          ResultCard(
            status: result.status,
            title: statusTitle(result.status),
            detail: reasons.isEmpty
                ? AppStrings.noRiskFound
                : reasons.join('\n'),
          ),
          FreeClaimsList(claims: result.freeClaims),
          for (final note in footnotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                note,
                style: const TextStyle(color: AppColors.textSoft),
              ),
            ),
          const Text(
            AppStrings.checkPackage,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
