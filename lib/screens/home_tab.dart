// Ana sayfa sekmesi: karşılama ve tarama düğmeleri.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_store.dart';
import '../services/own_items.dart';
import '../services/profile_store.dart';
import '../services/record_check.dart';
import '../services/result_text.dart';
import '../services/scan_stats.dart';
import '../widgets/motion.dart';
import '../widgets/record_style.dart';
import '../widgets/scan_button.dart';
import '../widgets/stat_bars.dart';
import '../widgets/notice_dialog.dart';
import '../services/barcode_reader.dart';
import 'dev_analyze_screen.dart';
import '../services/label_reader.dart';
import 'label_scan_screen.dart';
import 'product_lookup_screen.dart';
import 'result_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, this.active = true, required this.onOpenStats});

  /// Sekme şu an görünüyor mu?
  final bool active;

  /// Sonuç kutusuna dokununca İstatistik sekmesini açar.
  final VoidCallback onOpenStats;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _busy = false;
  List<String> _sensitivities = []; // seçili hassasiyetlerin adları
  // Bütün taramalar: hepsi sayılır, son ikisi listelenir.
  List<ScanRecord> _records = [];
  Set<String>? _selected; // hassasiyet kimlikleri; null: okunamadı
  bool _profileRead = false; // profil okuması bitti mi?

  final HistoryStore _history = HistoryStore.instance;
  final String? _userId = AuthService.instance.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _history.changes.addListener(_loadRecent);
    _loadProfile();
    _loadRecent();
  }

  @override
  void didUpdateWidget(HomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Profil sekmesinden dönülünce seçimler yeniden okunur.
    if (widget.active && !oldWidget.active) _loadProfile();
  }

  @override
  void dispose() {
    _history.changes.removeListener(_loadRecent);
    super.dispose();
  }

  // Okunamazsa ana sayfa süssüz kalır; hata Profil/Geçmiş sekmesinde görünür.
  Future<void> _loadProfile() async {
    final userId = _userId;
    if (userId == null) return;
    final selected = await loadSelectionsOrNull(userId);
    if (!mounted) return;
    setState(() {
      _profileRead = true;
      _selected = selected;
      if (selected == null) return;
      _sensitivities = [
        for (final item in AppStrings.sensitivities)
          if (selected.contains(item.id)) item.name,
        for (final id in selected)
          if (isOwnItem(id)) ownItemName(id),
      ];
    });
  }

  Future<void> _loadRecent() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final records = await _history.list(userId);
      if (!mounted) return;
      setState(() => _records = records);
    } catch (_) {}
  }

  // Fotoğraf çek, okut; hata olursa mesaj, İçindekiler yoksa pencere göster.
  Future<void> _scanLabel() async {
    setState(() => _busy = true);
    ScanEnd? end;
    try {
      final photo = await LabelReader.instance.takePhoto(context);
      if (!mounted) {
        // Sayfa kapanmışsa fotoğrafı cihazda bırakma.
        photo?.delete();
        return;
      }
      if (photo != null) {
        end = await Navigator.of(context).push<ScanEnd>(
          MaterialPageRoute(builder: (_) => LabelScanScreen(photo: photo)),
        );
      }
    } catch (_) {
      end = ScanEnd.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == ScanEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end == ScanEnd.noIngredients) {
      final retake = await showDialog<bool>(
        context: context,
        builder: (context) => NoticeDialog(
          icon: Icons.document_scanner_outlined,
          title: AppStrings.noIngredientsTitle,
          messages: const [AppStrings.noIngredientsBody],
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.retake),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.close),
            ),
          ],
        ),
      );
      if (retake == true && mounted) _scanLabel();
    }
  }

  // Barkod oku, ürünü ara; hata olursa mesaj, ürün ya da internet yoksa pencere göster.
  Future<void> _scanBarcode() async {
    setState(() => _busy = true);
    String? barcode;
    LookupEnd? end;
    try {
      barcode = await BarcodeReader.instance.scan(context);
      if (!mounted) return;
      if (barcode != null) end = await _lookUp(barcode);
    } catch (_) {
      end = LookupEnd.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == LookupEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end == LookupEnd.notFound || end == LookupEnd.offline) {
      await _showLookupProblem(barcode!, offline: end == LookupEnd.offline);
    }
  }

  Future<LookupEnd?> _lookUp(String barcode) {
    return Navigator.of(context).push<LookupEnd>(
      MaterialPageRoute(builder: (_) => ProductLookupScreen(barcode: barcode)),
    );
  }

  // Aynı barkodu yeniden sorar (internet açıldıktan sonra).
  Future<void> _retryLookUp(String barcode) async {
    setState(() => _busy = true);
    final end = await _lookUp(barcode);
    if (!mounted) return;
    setState(() => _busy = false);
    if (end == LookupEnd.error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    } else if (end != null) {
      await _showLookupProblem(barcode, offline: end == LookupEnd.offline);
    }
  }

  // "Ürün bulunamadı" ya da "İnternet yok" penceresi.
  Future<void> _showLookupProblem(
    String barcode, {
    required bool offline,
  }) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: offline ? Icons.wifi_off : Icons.search_off,
        title: offline ? AppStrings.offlineTitle : AppStrings.productNotFound,
        messages: offline
            // K5: internet kapalıyken de "Ürün bulunamadı…" yazısı görünür.
            ? const [AppStrings.productNotFound, AppStrings.offlineHint]
            : const [AppStrings.notFoundHint],
        actions: [
          FilledButton.icon(
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text(AppStrings.scanTheLabel),
            onPressed: () => Navigator.of(context).pop('label'),
          ),
          if (offline) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text(AppStrings.retry),
              onPressed: () => Navigator.of(context).pop('retry'),
            ),
          ],
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.close),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'label') _scanLabel();
    if (choice == 'retry') _retryLookUp(barcode);
  }

  // Seçili hassasiyetler: en çok dört tanesi ve kalanların sayısı.
  Widget _chips() {
    const limit = 4;
    final rest = _sensitivities.length - limit;
    return Wrap(
      spacing: 8,
      children: [
        for (final name in _sensitivities.take(limit)) Chip(label: Text(name)),
        if (rest > 0) Chip(label: Text('+$rest')),
      ],
    );
  }

  // Son tarama satırı; dokununca kayıtlı sonuç açılır.
  Widget _recentRow(ScanRecord record) {
    final stale = staleReason(record, selected: _selected, all: _records);
    final status = shownStatus(record, stale);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: context.colors.glass,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: context.colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ResultScreen.record(record, stale: stale),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  color: statusFill(status, context.colors),
                  size: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recordTitle(record),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        AppStrings.dateTime(record.createdAt),
                        style: TextStyle(
                          color: context.colors.textSoft,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  stale == null
                      ? statusTitle(record.status)
                      : AppStrings.scanAgain,
                  style: TextStyle(
                    color: statusColor(status, context.colors),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthService.instance.currentUser?.username ?? '';
    // Profil okunmadan eski yeşil sonuç denetlenemez; o ana dek gösterilmez.
    final recent = _profileRead
        ? _records.take(2).toList()
        : const <ScanRecord>[];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.hello(name),
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (_sensitivities.isNotEmpty) ...[
            const SizedBox(height: 8),
            _chips(),
          ],
          const SizedBox(height: 16),
          ScanButton(
            icon: Icons.qr_code_scanner,
            label: AppStrings.scanBarcode,
            onPressed: _busy ? null : _scanBarcode,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text(AppStrings.scanLabel),
            onPressed: _busy ? null : _scanLabel,
          ),
          if (_records.isNotEmpty) ...[
            const SizedBox(height: 24),
            StatusColumns(
              stats: computeStats(_records, now: DateTime.now()),
              onTap: widget.onOpenStats,
            ),
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              AppStrings.recentScans,
              style: TextStyle(
                color: context.colors.textSoft,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final (index, record) in recent.indexed)
              Entrance(
                key: ValueKey(record.id),
                index: index,
                child: _recentRow(record),
              ),
          ],
          // Yalnızca debug sürümünde görünür.
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.science_outlined),
              label: const Text(AppStrings.devTryText),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DevAnalyzeScreen()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
