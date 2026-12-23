// Ekranların arkasındaki koyu zemin ve üzerinde dolaşan bulanık mor ışıklar.
// Gerçek bulanıklaştırma filtresi kullanılmaz (telefonu yorar): kenarı
// yavaşça saydamlaşan daireler aynı görüntüyü verir.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app_theme.dart';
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
          child: CustomPaint(painter: _LightsPainter(_controller)),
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
  const _Light(
    this.color, {
    required this.x,
    required this.y,
    required this.moveX,
    required this.moveY,
    required this.size,
    this.turnsX = 1,
    this.turnsY = 1,
    this.phase = 0,
  });

  final Color color;
  final double x, y, moveX, moveY, size, phase;
  final int turnsX, turnsY;
}

const List<_Light> _lights = [
  _Light(Color(0xD97B2CBF), x: .25, y: .14, moveX: .35, moveY: .12, size: .85),
  _Light(
    Color(0x99C2378F),
    x: .80,
    y: .45,
    moveX: .32,
    moveY: .20,
    size: .75,
    turnsY: 2,
    phase: .35,
  ),
  _Light(
    Color(0xA64C3BCF),
    x: .30,
    y: .80,
    moveX: .40,
    moveY: .14,
    size: .90,
    turnsX: 2,
    phase: .60,
  ),
  _Light(
    Color(0x8C9D4EDD),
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

class _LightsPainter extends CustomPainter {
  _LightsPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.background);
    final time = animation.value;
    for (final light in _lights) {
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
        ..shader = RadialGradient(
          colors: [light.color, light.color.withValues(alpha: 0)],
        ).createShader(circle);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_LightsPainter oldDelegate) => false;
}
