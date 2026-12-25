// Kamera, barkod ve kırpma ekranları: zemini siyah olduğu için açık temada da
// koyu temanın renklerini kullanır.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/theme_settings.dart';

class NightOnly extends StatelessWidget {
  const NightOnly({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // AnnotatedRegion: telefonun saat ve pil simgelerini açık renk yapar.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: ThemeSettings.look.value.theme(light: false),
        child: child,
      ),
    );
  }
}
