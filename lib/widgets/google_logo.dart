// Google'ın dört renkli "G" simgesi (giriş düğmesinde kullanılır).

import 'dart:math';

import 'package:flutter/material.dart';

class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _GooglePainter());
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.22;
    final ring = (Offset.zero & size).deflate(stroke / 2);
    // Açılar derece; 0 sağ, saat yönünde artar.
    void arc(double start, double sweep, Color color) => canvas.drawArc(
      ring,
      start * pi / 180,
      sweep * pi / 180,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
    arc(0, 48, const Color(0xFF4285F4));
    arc(48, 100, const Color(0xFF34A853));
    arc(148, 60, const Color(0xFFFBBC05));
    arc(208, 108, const Color(0xFFEA4335));
    // Ortadan sağa uzanan mavi çizgi.
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * 0.5,
        size.height * 0.5 - stroke / 2,
        size.width,
        size.height * 0.5 + stroke / 2,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(_GooglePainter oldDelegate) => false;
}
