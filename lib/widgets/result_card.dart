// Renkli sonuç kartı: ürünün uygun, dikkat veya uygun değil olduğunu gösterir.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/result_status.dart';

// Eski importlar bozulmasın diye enum buradan da dışarı açılır.
export '../models/result_status.dart';

/// Solda ikon, sağda başlık ve açıklama olan kart. Renk ve ikon `status`'tan gelir.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.status,
    required this.title,
    required this.detail,
  });

  final ResultStatus status;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    // Duruma göre yazı/ikon rengi, zemin rengi ve ikon seçilir.
    final Color color;
    final Color background;
    final IconData icon;
    switch (status) {
      case ResultStatus.safe:
        color = AppColors.safe;
        background = AppColors.safeBg;
        icon = Icons.check_circle_outline;
      case ResultStatus.caution:
        color = AppColors.caution;
        background = AppColors.cautionBg;
        icon = Icons.error_outline;
      case ResultStatus.danger:
        color = AppColors.danger;
        background = AppColors.dangerBg;
        icon = Icons.cancel_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(detail, style: const TextStyle(color: AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
