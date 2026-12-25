// Seçili yazı tipinin boy farkını giderir (ör. Caveat'ın harfleri küçüktür).

import 'package:flutter/material.dart';

import '../services/theme_settings.dart';

class FontScale extends StatelessWidget {
  const FontScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = ThemeSettings.font.value.scale;
    if (scale == 1) return child;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: _FontScaler(MediaQuery.textScalerOf(context), scale),
      ),
      child: child,
    );
  }
}

/// Telefonun yazı boyu ayarının üstüne sabit bir çarpan koyar.
class _FontScaler extends TextScaler {
  const _FontScaler(this.phone, this.scaleFactor);

  final TextScaler phone;
  final double scaleFactor;

  @override
  double scale(double fontSize) => phone.scale(fontSize) * scaleFactor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _FontScaler &&
      other.phone == phone &&
      other.scaleFactor == scaleFactor;

  @override
  int get hashCode => Object.hash(phone, scaleFactor);
}
