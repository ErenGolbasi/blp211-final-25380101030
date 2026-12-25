// Temaların arka planda hareket eden desenleri. `time` 0'dan 1'e gidip başa
// döner; hareketler tam tur attığı için dönüşte sıçrama olmaz.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app_shape.dart';
import '../app_theme.dart';

void paintMotif(
  Canvas canvas,
  Size size,
  double time,
  Motif motif,
  AppColors colors,
) {
  switch (motif) {
    case Motif.none:
      break;
    case Motif.waves:
      _waves(canvas, size, time, colors);
    case Motif.sun:
      _sun(canvas, size, time, colors);
    case Motif.petals:
      _petals(canvas, size, time, colors);
    case Motif.grid:
      _grid(canvas, size, time, colors);
  }
}

// Okyanus: altta üst üste üç dalga, farklı yönlere akar.
void _waves(Canvas canvas, Size size, double time, AppColors colors) {
  for (final (i, turns) in [1, -1, 2].indexed) {
    final top = size.height * (.70 + .09 * i);
    final height = size.height * .022;
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      final angle = 2 * pi * (x / size.width * 1.5 + time * turns + i * .3);
      path.lineTo(x, top + height * sin(angle));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = colors.accent.withValues(alpha: .10),
    );
  }
}

// Gün batımı: ufukta yavaşça inip çıkan, alt yarısı çizgili güneş.
void _sun(Canvas canvas, Size size, double time, AppColors colors) {
  final radius = size.width * .40;
  final center = Offset(
    size.width / 2,
    size.height * (.80 + .025 * sin(2 * pi * time)),
  );
  final circle = Rect.fromCircle(center: center, radius: radius);
  final paint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        colors.cautionFill.withValues(alpha: .34),
        colors.accent.withValues(alpha: .20),
      ],
    ).createShader(circle);
  canvas
    ..save()
    ..clipPath(Path()..addOval(circle))
    ..drawRect(
      Rect.fromLTRB(circle.left, circle.top, circle.right, center.dy),
      paint,
    );
  // Aşağı indikçe çizgiler incelir, aralar açılır.
  const bands = 6;
  final step = radius / bands;
  for (var i = 0; i < bands; i++) {
    final gap = step * (.15 + .1 * i);
    canvas.drawRect(
      Rect.fromLTRB(
        circle.left,
        center.dy + step * i + gap,
        circle.right,
        center.dy + step * (i + 1),
      ),
      paint,
    );
  }
  canvas.restore();
}

// Gül: yukarıdan aşağı sallanarak süzülen yapraklar.
void _petals(Canvas canvas, Size size, double time, AppColors colors) {
  const count = 14;
  final paint = Paint()..color = colors.accent.withValues(alpha: .20);
  for (var i = 0; i < count; i++) {
    // Her yaprağın yeri sırasından hesaplanır; hep aynı desen çıkar.
    final fall = (i * .618 + time * (1 + i % 2)) % 1;
    final sway = sin(2 * pi * (time * 2 + i * .27));
    final length = 16.0 + 5 * (i % 4);
    canvas
      ..save()
      ..translate(
        size.width * ((i * .371 + .05) % 1) + 18 * sway,
        size.height * (fall * 1.1 - .05),
      )
      ..rotate(i + .6 * sway)
      ..drawPath(
        Path()
          ..moveTo(0, -length / 2)
          ..quadraticBezierTo(length * .6, 0, 0, length / 2)
          ..quadraticBezierTo(-length * .6, 0, 0, -length / 2),
        paint,
      )
      ..restore();
  }
}

// Grafit: çaprazlama kayan ince ızgara.
void _grid(Canvas canvas, Size size, double time, AppColors colors) {
  const gap = 36.0;
  final shift = (time * 4 % 1) * gap;
  final paint = Paint()
    ..color = colors.textSoft.withValues(alpha: .13)
    ..strokeWidth = 1;
  for (var x = shift - gap; x < size.width; x += gap) {
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
  }
  for (var y = shift - gap; y < size.height; y += gap) {
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }
}
