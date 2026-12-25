// Ana sayfanın sağ üstündeki güneş/ay anahtarı.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/theme_settings.dart';

class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});

  static const _duration = Duration(milliseconds: 300);

  // Topuzun altında kalan simge, topuzun üstündeki renge döner.
  Widget _icon(IconData icon, bool active, AppColors colors) => Expanded(
    child: Icon(
      icon,
      size: 18,
      color: active ? colors.onAccent : colors.textSoft,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = colors.brightness == Brightness.light;
    return Semantics(
      label: AppStrings.lightTheme,
      toggled: light,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: ThemeSettings.toggle,
        // Dokunma alanı 48, görünen anahtar 34 yükseklikte.
        child: SizedBox(
          width: 72,
          height: 48,
          child: Center(
            child: Container(
              width: 68,
              height: 34,
              padding: const EdgeInsets.all(3),
              decoration: ShapeDecoration(
                color: colors.glass,
                shape: context.shape.button.copyWith(
                  side: BorderSide(color: colors.border),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Topuz: açıkta solda (güneş), koyuda sağda (ay).
                  AnimatedAlign(
                    duration: _duration,
                    curve: Curves.easeOutBack,
                    alignment: light
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(
                      width: 30,
                      height: 26,
                      decoration: ShapeDecoration(
                        color: colors.accent,
                        shape: context.shape.button,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _icon(Icons.light_mode, light, colors),
                      _icon(Icons.dark_mode, !light, colors),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
