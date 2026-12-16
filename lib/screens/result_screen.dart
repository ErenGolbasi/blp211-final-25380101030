// Sonuç sayfası: örnek bir sonucu kart olarak gösterir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../widgets/result_card.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.resultTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          // Bunun örnek veri olduğunu belirten küçük etiket.
          Text(AppStrings.sample, style: TextStyle(color: AppColors.textSoft)),
          SizedBox(height: 8),
          ResultCard(
            status: ResultStatus.danger,
            title: AppStrings.sampleResultTitle,
            detail: AppStrings.sampleResultDetail,
          ),
          Text(
            AppStrings.checkPackage,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
