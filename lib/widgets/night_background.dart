// Ekranların arkasındaki zemin ve üzerinde dolaşan bulanık ışıklar; renkleri
// temadan gelir.
// Gerçek bulanıklaştırma filtresi kullanılmaz (telefonu yorar): kenarı
// yavaşça saydamlaşan daireler aynı görüntüyü verir.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app_shape.dart';
import '../app_theme.dart';
import 'motif.dart';
import 'motion.dart';

// Bir ışığın bütün bir turu.
const Duration _period = Duration(seconds: 14);

class NightBackground extends StatefulWidget {
  const NightBackground({super.key, required this.child});

  final Widget child;

  @override
  State<NightBackground> createState() => _NightBackgroundState();
}

class _NightBackgroundState extends State<NightBackground>
    with SingleTickerProviderStateMixin {
  // 0'dan 1'e giden sayaç; ışıkların yeri bu sayıdan hesaplanır.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!canLoop(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      // Saate göre başlar: ekran değişince ışıklar baştan sıçramaz.
      final now = DateTime.now().millisecondsSinceEpoch;
      _controller.value =
          (now % _period.inMilliseconds) / _period.inMilliseconds;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // RepaintBoundary: yalnız ışıklar yeniden çizilir, ekranın kalanı değil.
        RepaintBoundary(
          child: CustomPaint(
            painter: LightsPainter(
              _controller,
              context.colors,
              context.shape.motif,
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Tek bir ışık. x, y, moveX, moveY ve size ekran genişliği/yüksekliğinin
/// oranıdır; turnsX ve turnsY bir turda kaç kez gidip geldiğidir (tam sayı
/// olduğu için döngü başa dönerken sıçrama olmaz).
class _Light {
  const _Light({
    required this.x,
    required this.y,
    required this.moveX,
    required this.moveY,
    required this.size,
    this.turnsX = 1,
    this.turnsY = 1,
    this.phase = 0,
  });

  final double x, y, moveX, moveY, size, phase;
  final int turnsX, turnsY;
}

// Sıraları AppColors.lights'taki renklerle aynıdır.
const List<_Light> _lights = [
  _Light(x: .25, y: .14, moveX: .35, moveY: .12, size: .85),
  _Light(
    x: .80,
    y: .45,
    moveX: .32,
    moveY: .20,
    size: .75,
    turnsY: 2,
    phase: .35,
  ),
  _Light(
    x: .30,
    y: .80,
    moveX: .40,
    moveY: .14,
    size: .90,
    turnsX: 2,
    phase: .60,
  ),
  _Light(
    x: .65,
    y: .20,
    moveX: .30,
    moveY: .25,
    size: .55,
    turnsX: 2,
    turnsY: 3,
    phase: .80,
  ),
];

/// Zemin, ışıklar ve temanın deseni. Market'teki önizleme de bunu kullanır.
class LightsPainter extends CustomPainter {
  LightsPainter(this.animation, this.colors, this.motif)
    : super(repaint: animation);

  final Animation<double> animation;
  final AppColors colors;
  final Motif motif;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.background);
    final time = animation.value;
    for (final (index, light) in _lights.indexed) {
      final color = colors.lights[index];
      double wave(int turns) => sin(2 * pi * (time * turns + light.phase));
      final center = Offset(
        size.width * (light.x + light.moveX * wave(light.turnsX)),
        size.height *
            (light.y +
                light.moveY *
                    cos(2 * pi * (time * light.turnsY + light.phase))),
      );
      // Işık hareket ederken hafifçe büyüyüp küçülür.
      final radius = size.width * light.size * (1 + .15 * wave(1));
      final circle = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(circle);
      canvas.drawCircle(center, radius, paint);
    }
    paintMotif(canvas, size, time, motif, colors);
  }

  @override
  bool shouldRepaint(LightsPainter old) =>
      old.colors != colors || old.motif != motif;
}
