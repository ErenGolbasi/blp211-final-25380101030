// Sonuç: çizilerek dolan renkli halka, büyük başlık ve her neden için kutu.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/result_status.dart';
import 'record_style.dart';

// Eski importlar bozulmasın diye enum buradan da dışarı açılır.
export '../models/result_status.dart';

/// Renk ve ikon `status`'tan gelir; `detail`'in her satırı ayrı kutu olur.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.status,
    required this.title,
    required this.detail,
    this.action,
  });

  final ResultStatus status;
  final String title;
  final String detail;

  /// Başlığın hemen altında, nedenlerden önce duran düğme (Sesli oku).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // Duruma göre yazı/ikon rengi, zemin rengi ve ikon seçilir.
    final Color color;
    final Color background;
    final IconData icon;
    switch (status) {
      case ResultStatus.safe:
        color = context.colors.safe;
        background = context.colors.safeBg;
        icon = Icons.check_rounded;
      case ResultStatus.caution:
        color = context.colors.caution;
        background = context.colors.cautionBg;
        icon = Icons.priority_high_rounded;
      case ResultStatus.danger:
        color = context.colors.danger;
        background = context.colors.dangerBg;
        icon = Icons.close_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _VerdictRing(
              color: statusFill(status, context.colors),
              icon: icon,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          ?action,
          const SizedBox(height: 14),
          for (final line in detail.split('\n'))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.colors.border),
              ),
              child: Text(line, style: TextStyle(color: context.colors.text)),
            ),
        ],
      ),
    );
  }
}

// Halka 0'dan tam daireye çizilir, ikon zıplayarak büyür (bir kez oynar).
class _VerdictRing extends StatelessWidget {
  const _VerdictRing({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      builder: (context, value, _) {
        // İkon halkanın ortasından sonra, hafif taşarak (easeOutBack) gelir.
        final pop = const Interval(
          .35,
          1,
          curve: Curves.easeOutBack,
        ).transform(value);
        return Container(
          width: 164,
          height: 164,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.card,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: .45 * value),
                blurRadius: 48,
              ),
            ],
          ),
          child: CustomPaint(
            painter: _RingPainter(
              color,
              context.colors.border,
              Curves.easeOutCubic.transform(value),
            ),
            child: Center(
              child: Transform.scale(
                scale: pop,
                child: Icon(icon, size: 82, color: color),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.track, this.progress);

  final Color color;
  final Color track; // soluk iz
  final double progress; // 0: boş, 1: tam daire

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..color = track;
    final rect = (Offset.zero & size).deflate(8);
    canvas.drawArc(rect, 0, 2 * pi, false, paint); // soluk iz
    paint.color = color;
    canvas.drawArc(rect, -pi / 2, 2 * pi * progress, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
