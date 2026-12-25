// Temanın küçük önizlemesi: zemini, deseni, tarama düğmesi ve düğme biçimi.

import 'package:flutter/material.dart';

import '../app_looks.dart';
import '../app_theme.dart';
import 'night_background.dart';

class LookPreview extends StatelessWidget {
  const LookPreview({super.key, required this.look, this.height = 132});

  final AppLook look;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Önizleme, uygulama açık temadaysa açık hâlini gösterir.
    final light = context.colors.brightness == Brightness.light;
    final colors = look.colors(light: light);
    final shape = look.shape;
    return ExcludeSemantics(
      child: Container(
        width: height * .68,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(shape: shape.boxWith(colors.border)),
        child: CustomPaint(
          // Durgun görüntü: listede birden çok önizleme telefonu yormasın.
          painter: LightsPainter(
            const AlwaysStoppedAnimation(.1),
            colors,
            shape.motif,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Container(
                  width: height * .38,
                  height: height * .38,
                  decoration: ShapeDecoration(
                    shape: shape.scan is RoundedRectangleBorder
                        // Küçükte de kare görünsün diye köşe küçültülür.
                        ? RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(height * .1),
                          )
                        : shape.scan,
                    gradient: RadialGradient(
                      center: const Alignment(-.4, -.5),
                      radius: 1.1,
                      colors: colors.scan,
                    ),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                Container(
                  height: 16,
                  decoration: ShapeDecoration(
                    color: colors.accent,
                    shape: shape.button,
                  ),
                ),
                Container(
                  height: 16,
                  decoration: ShapeDecoration(
                    color: colors.glass,
                    shape: shape.button.copyWith(
                      side: BorderSide(color: colors.border),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
