// Geçmiş sekmesi: örnek 3 satır; her birinde durum rengini gösteren nokta var.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import 'result_screen.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  // (renk, ürün adı, tarih) örnekleri; üç durum da görünsün diye farklı renkler.
  static const _rows = [
    (AppColors.danger, AppStrings.historyProduct1, AppStrings.historyDate1),
    (AppColors.caution, AppStrings.historyProduct2, AppStrings.historyDate2),
    (AppColors.safe, AppStrings.historyProduct3, AppStrings.historyDate3),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // Satırların örnek veri olduğunu belirten küçük etiket.
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            AppStrings.sample,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ),
        for (final (color, product, date) in _rows)
          ListTile(
            leading: Icon(Icons.circle, color: color, size: 16), // renkli nokta
            title: Text(product),
            subtitle: Text(date),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ResultScreen(
                  result: sampleResult,
                  reasons: sampleReasons,
                  isSample: true,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
