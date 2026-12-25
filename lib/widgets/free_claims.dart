// Etiketin "içermez" dediği maddelerin listesi (Sonuç ve deneme sayfası).

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';

/// Başlık ve her beyan için bir satır; beyan yoksa hiçbir şey göstermez.
class FreeClaimsList extends StatelessWidget {
  const FreeClaimsList({super.key, required this.claims});

  final List<String> claims;

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.accentSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.freeClaimsTitle,
            style: TextStyle(
              color: context.colors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (final claim in claims)
            Text(
              '• ${AppStrings.freeClaim(claim)}',
              style: TextStyle(color: context.colors.text),
            ),
        ],
      ),
    );
  }
}
