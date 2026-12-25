// İstatistik çizimleri: cam kutu, üç sütun, renk şeridi ve yatay çubuk.
// Renk tek başına bırakılmaz; yanında hep simge, yazı ve sayı vardır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../services/scan_stats.dart';
import 'record_style.dart';

/// Kısa durum adı; Geçmiş'teki filtrelerle aynı.
String statusLabel(ResultStatus status) => switch (status) {
  ResultStatus.safe => AppStrings.filterSafe,
  ResultStatus.caution => AppStrings.resultCaution,
  ResultStatus.danger => AppStrings.resultDanger,
};

IconData statusIcon(ResultStatus status) => switch (status) {
  ResultStatus.safe => Icons.check_circle_outline,
  ResultStatus.caution => Icons.warning_amber_rounded,
  ResultStatus.danger => Icons.highlight_off,
};

/// Çubukları 0'dan boyuna uzatır. [play] false iken çubuklar kapalı durur;
/// böylece hareket, sekme açılınca görünür.
class Grow extends StatelessWidget {
  const Grow({super.key, this.play = true, required this.builder});

  final bool play;

  /// value: 0 (kapalı) ile 1 (tam boy) arası.
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return builder(context, 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: play ? 1 : 0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => builder(context, value),
    );
  }
}

/// Yarı saydam, köşeleri yuvarlak kutu; [onTap] verilirse dokunulabilir.
class GlassBox extends StatelessWidget {
  const GlassBox({super.key, this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: context.colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

/// Ana sayfadaki küçük kutu: uygun, dikkat ve uygun değil sütunları.
class StatusColumns extends StatelessWidget {
  const StatusColumns({super.key, required this.stats, required this.onTap});

  final ScanStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // En yüksek sütun en büyük sayınındır; diğerleri ona göre kısalır.
    final highest = ResultStatus.values
        .map(stats.count)
        .reduce((a, b) => a > b ? a : b);
    return GlassBox(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AppStrings.scanResults,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.textSoft),
            ],
          ),
          const SizedBox(height: 12),
          Grow(
            builder: (context, grow) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final status in ResultStatus.values)
                  Expanded(
                    child: StatusColumn(
                      status: status,
                      count: stats.count(status),
                      share: highest == 0
                          ? 0
                          : stats.count(status) / highest * grow,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek sütun: üstte sayı, ortada çubuk, altta simge ve ad.
class StatusColumn extends StatelessWidget {
  const StatusColumn({
    super.key,
    required this.status,
    required this.count,
    required this.share,
  });

  final ResultStatus status;
  final int count;

  /// Çubuğun boyu: 0 ile 1 arası.
  final double share;

  static const double _maxHeight = 56;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Sabit yükseklikli alan: çubukların tabanı aynı çizgide kalır.
        SizedBox(
          height: _maxHeight + 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // FittedBox: büyük yazı ayarında sayı küçülür, taşmaz.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 36,
                height: 3 + (_maxHeight - 3) * share, // 0'da ince çizgi
                decoration: BoxDecoration(
                  color: statusFill(status, context.colors),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Icon(
          statusIcon(status),
          color: statusColor(status, context.colors),
          size: 18,
        ),
        const SizedBox(height: 2),
        Text(
          statusLabel(status),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.textSoft, fontSize: 13),
        ),
      ],
    );
  }
}

/// Bütün taramaların renklere bölünmüş tek şeridi. Sayılar altındaki
/// listede yazdığı için ekran okuyucu şeridi atlar.
class StatusSplitBar extends StatelessWidget {
  const StatusSplitBar({super.key, required this.stats, required this.grow});

  final ScanStats stats;
  final double grow;

  @override
  Widget build(BuildContext context) {
    final parts = [
      for (final status in ResultStatus.values)
        if (stats.count(status) > 0) status,
    ];
    return ExcludeSemantics(
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: grow,
        child: Row(
          spacing: 2,
          children: [
            for (final status in parts)
              // flex: genişlik, tarama sayısıyla orantılı.
              Expanded(
                flex: stats.count(status),
                child: Container(
                  height: 20,
                  decoration: BoxDecoration(
                    color: statusFill(status, context.colors),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bir hassasiyetin satırı: adı, sayısı ve altında yatay çubuğu.
class TriggerBar extends StatelessWidget {
  const TriggerBar({
    super.key,
    required this.trigger,
    required this.highest,
    required this.grow,
  });

  final TriggerCount trigger;

  /// Listedeki en büyük sayı; onun çubuğu tam boydur.
  final int highest;

  final double grow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(AppStrings.sensitivityLabel(trigger.id))),
              const SizedBox(width: 12),
              Text(
                '${trigger.count}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FractionallySizedBox(
            widthFactor: trigger.count / highest * grow,
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: context.colors.accent,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
