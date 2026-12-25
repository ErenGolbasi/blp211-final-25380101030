// İstatistik sekmesi: toplam tarama, renk dağılımı ve en çok uyarı verenler.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_store.dart';
import '../services/scan_stats.dart';
import '../widgets/record_style.dart';
import '../widgets/stat_bars.dart';

class StatsTab extends StatefulWidget {
  const StatsTab({super.key, this.active = true});

  /// Sekme şu an görünüyor mu? Çubuklar açılınca uzar.
  final bool active;

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  final HistoryStore _store = HistoryStore.instance;
  // Bir kez okunur: çıkış yapılırken currentUser boşalır.
  final String _userId = AuthService.instance.currentUser!.id;

  List<ScanRecord>? _records; // null: henüz okunmadı
  bool _loadFailed = false;
  StatsPeriod _period = StatsPeriod.all;

  @override
  void initState() {
    super.initState();
    // Yeni tarama ya da silme olunca sayılar yenilenir.
    _store.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _store.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final records = await _store.list(_userId);
      if (!mounted) return;
      setState(() {
        _records = records;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  Widget _periods() {
    const labels = {
      StatsPeriod.all: AppStrings.filterAll,
      StatsPeriod.last30Days: AppStrings.last30Days,
    };
    return Wrap(
      spacing: 8,
      children: [
        for (final MapEntry(key: period, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            showCheckmark: false,
            selected: _period == period,
            onSelected: (_) => setState(() => _period = period),
          ),
      ],
    );
  }

  // Büyük sayı, renk şeridi ve her rengin sayısı.
  Widget _totals(ScanStats stats, double grow) {
    return GlassBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${stats.total}',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          Text(
            AppStrings.scansUnit,
            style: TextStyle(color: context.colors.textSoft),
          ),
          const SizedBox(height: 16),
          StatusSplitBar(stats: stats, grow: grow),
          const SizedBox(height: 4),
          for (final status in ResultStatus.values)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Icon(
                    statusIcon(status),
                    color: statusColor(status, context.colors),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(statusLabel(status))),
                  Text(
                    '${stats.count(status)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _triggers(ScanStats stats, double grow) {
    final soft = TextStyle(color: context.colors.textSoft, fontSize: 13);
    return GlassBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.topTriggers,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(AppStrings.topTriggersHint, style: soft),
          for (final trigger in stats.top)
            TriggerBar(
              trigger: trigger,
              highest: stats.top.first.count,
              grow: grow,
            ),
          if (stats.top.isEmpty && stats.withoutDetail == 0)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Text(AppStrings.noTriggers),
            ),
          if (stats.withoutDetail > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                AppStrings.withoutDetail(stats.withoutDetail),
                style: soft,
              ),
            ),
        ],
      ),
    );
  }

  Widget _smallBox(int count, String label) {
    return Expanded(
      child: GlassBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: TextStyle(color: context.colors.textSoft, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    // Eski sayılar varsa hata olsa da ekranda kalır.
    if (records == null) {
      return _loadFailed
          ? const Center(child: Text(AppStrings.unexpectedError))
          : const SizedBox.shrink(); // kısa okuma anı
    }
    if (records.isEmpty) {
      return const Center(child: Text(AppStrings.historyEmpty));
    }
    final stats = computeStats(records, period: _period, now: DateTime.now());
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Grow(
        play: widget.active,
        builder: (context, grow) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _periods(),
            if (stats.total == 0)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  AppStrings.noScansInPeriod,
                  textAlign: TextAlign.center,
                ),
              )
            else ...[
              _totals(stats, grow),
              _triggers(stats, grow),
              // Üç kutu aynı boyda dursun.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    _smallBox(stats.labels, AppStrings.statLabels),
                    _smallBox(stats.barcodes, AppStrings.statBarcodes),
                    _smallBox(stats.favorites, AppStrings.statFavorites),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
