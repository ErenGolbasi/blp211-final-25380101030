// Yazı tipinin küçük önizlemesi: kendi harfleriyle "Ağ".

import 'package:flutter/material.dart';

import '../app_fonts.dart';
import '../app_theme.dart';

/// Yazı tipinin kendisiyle yazılmış metin.
TextStyle fontStyle(AppFont font, {required double size, FontWeight? weight}) =>
    TextStyle(
      // Aile verilmezse o an seçili yazı tipi görünürdü.
      fontFamily: font.family ?? 'Roboto',
      fontSize: size * font.scale,
      fontWeight: weight,
    );

class FontPreview extends StatelessWidget {
  const FontPreview({super.key, required this.font});

  final AppFont font;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 90,
        height: 90,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: context.colors.accentSoft,
          shape: context.shape.boxWith(context.colors.border),
        ),
        // Telefonun yazı boyu büyükse de kutudan taşmaz.
        child: FittedBox(
          child: Text(
            'Ağ',
            style: fontStyle(font, size: 38, weight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
