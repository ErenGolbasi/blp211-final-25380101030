// Ana sayfadaki büyük yuvarlak "Barkod okut" düğmesi: nefes alır ve
// çevresine dalga halkaları yayar. Biçimi ve rengi temadan gelir.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'motion.dart';

class ScanButton extends StatefulWidget {
  const ScanButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  State<ScanButton> createState() => _ScanButtonState();
}

class _ScanButtonState extends State<ScanButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!canLoop(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Dışarı doğru büyürken solan halka. `shift` iki halkayı ayırır.
  Widget _ring(double shift) {
    final t = (_controller.value + shift) % 1;
    return IgnorePointer(
      child: Transform.scale(
        scale: .84 + .48 * t,
        child: Container(
          width: 200,
          height: 200,
          decoration: ShapeDecoration(
            shape: context.shape.scan.copyWith(
              side: BorderSide(
                color: context.colors.accent.withValues(alpha: .8 * (1 - t)),
                width: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: 172,
      height: 172,
      child: FilledButton(
        onPressed: widget.onPressed,
        style: FilledButton.styleFrom(
          shape: context.shape.scan,
          minimumSize: Size.zero,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: context.colors.scan.first,
          elevation: 18,
          side: const BorderSide(color: Color(0x4DFFFFFF)),
          // Düğmenin içine geçişli (gradyan) zemin çizilir.
          backgroundBuilder: (context, states, child) => DecoratedBox(
            decoration: ShapeDecoration(
              shape: context.shape.scan,
              gradient: RadialGradient(
                center: const Alignment(-.4, -.5),
                radius: 1.1,
                colors: context.colors.scan,
              ),
            ),
            child: child,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 54),
            const SizedBox(height: 10),
            Text(widget.label, style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );

    return SizedBox(
      height: 216,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            _ring(0),
            _ring(.5),
            Transform.scale(
              scale: 1 + .03 * sin(2 * pi * _controller.value),
              child: child,
            ),
          ],
        ),
        child: button,
      ),
    );
  }
}
