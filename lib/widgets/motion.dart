// Hareket ayarları ve ekrana kayarak gelen sarmalayıcı.

import 'package:flutter/material.dart';

/// Durmadan dönen animasyonlar açık mı? Testlerde kapatılır
/// (test/flutter_test_config.dart); yoksa testler bitmeyi bekler.
bool loopingAnimations = true;

/// Telefonda "animasyonları kaldır" açıksa da döngü başlatılmaz.
bool canLoop(BuildContext context) =>
    loopingAnimations && !MediaQuery.disableAnimationsOf(context);

/// İçindeki öğe aşağıdan yukarı kayıp belirir. `index` büyüdükçe daha geç
/// başlar; böylece satırlar sırayla gelir.
class Entrance extends StatelessWidget {
  const Entrance({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = index * 90; // milisaniye
    final total = 450 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      // Interval: sürenin ilk kısmında bekler, sonra hareket eder.
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
