// Sonuç sayfası: analiz sonucunu kart olarak ve neden satırlarıyla gösterir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/analysis.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_store.dart';
import '../services/record_check.dart';
import '../services/result_sharer.dart';
import '../services/result_text.dart';
import '../services/speech_script.dart';
import '../widgets/coins.dart';
import '../widgets/free_claims.dart';
import '../widgets/haptics.dart';
import '../widgets/night_background.dart';
import '../widgets/product_name_dialog.dart';
import '../widgets/record_style.dart';
import '../widgets/result_card.dart';
import '../widgets/share_card.dart';
import '../widgets/speech_button.dart';

class ResultScreen extends StatefulWidget {
  /// Yeni taramanın sonucu. Adı yoksa sayfa açılınca ürün adı sorulur.
  const ResultScreen({
    super.key,
    required this.result,
    required this.reasons,
    this.footnotes = const [],
    this.record,
    this.earnedCoins = 0,
  }) : fresh = true,
       stale = null;

  /// Kayıtlı sonucu olduğu gibi açar; yeniden analiz yapılmaz.
  ResultScreen.record(ScanRecord this.record, {super.key, this.stale})
    : result = AnalysisResult(
        status: record.status,
        // Sayfa neden satırlarını hazır alır; bulgular gerekmez.
        findings: const [],
        unreadable: false,
        noSensitivitiesSelected: false,
        freeClaims: record.claims,
      ),
      reasons = record.reasons,
      footnotes = record.footnotes,
      fresh = false,
      earnedCoins = 0;

  final AnalysisResult result;
  final List<String> reasons;

  /// Kaynak ve çeviri notları; her biri ayrı satır.
  final List<String> footnotes;

  /// Geçmişteki kayıt; numarası yoksa kaydedilememiştir, düzenlenemez.
  final ScanRecord? record;

  /// Bu taramanın kazandırdığı coin; 0 ise yazı çıkmaz.
  final int earnedCoins;

  /// Taramadan yeni mi çıktı? (geçmişten açılmadı)
  final bool fresh;

  /// Eski yeşil sonuç artık güvenilir değilse nedeni.
  final StaleReason? stale;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  // Ad ve favori değişince sayfadaki kopya da yenilenir.
  late ScanRecord? _record = widget.record;

  @override
  void initState() {
    super.initState();
    if (!widget.fresh) return;
    resultHaptic(widget.result.status);
    final record = _record;
    // Pencere ancak sayfa çizildikten sonra açılabilir.
    if (record?.id != null && record?.productName == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _editName(asking: true),
      );
    }
  }

  // Değişikliği geçmişe yazar; yazılamazsa sayfa eski hâlinde kalır.
  Future<void> _change(
    ScanRecord changed,
    Future<void> Function(String userId) write,
  ) async {
    try {
      await write(AuthService.instance.currentUser!.id);
      if (mounted) setState(() => _record = changed);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    }
  }

  // asking: yeni taramada ad sorulur ("Atla"); yoksa var olan ad düzenlenir.
  Future<void> _editName({bool asking = false}) async {
    if (!mounted) return;
    final record = _record!;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => ProductNameDialog(
        initialName: asking ? null : record.productName ?? '',
      ),
    );
    if (name == null) return; // Atla ya da Vazgeç
    await _change(
      record.copyWith(productName: name),
      (userId) => HistoryStore.instance.rename(userId, record.id!, name),
    );
  }

  Future<void> _toggleFavorite() async {
    final record = _record!;
    final favorite = !record.favorite;
    favoriteHaptic();
    await _change(
      record.copyWith(favorite: favorite),
      (userId) =>
          HistoryStore.instance.setFavorite(userId, record.id!, favorite),
    );
  }

  Future<void> _share(ScanRecord record) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.card,
      builder: (_) => ShareSheet(record: record),
    );
    // null: göndermeden kapatıldı.
    if (sent != false || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(AppStrings.shareFailed)));
  }

  // Ürün adı ve düzenleme kalemi.
  Widget _nameRow(ScanRecord record) {
    return Row(
      children: [
        Expanded(
          child: Text(
            recordTitle(record),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (record.id != null)
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: AppStrings.editName,
            onPressed: _editName,
          ),
      ],
    );
  }

  Widget _favoriteButton(ScanRecord record) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: OutlinedButton.icon(
        icon: Icon(
          record.favorite ? Icons.star : Icons.star_border,
          color: record.favorite ? context.colors.cautionFill : null,
        ),
        label: Text(
          record.favorite
              ? AppStrings.inSafeProducts
              : AppStrings.addSafeProduct,
        ),
        onPressed: _toggleFavorite,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final reasons = widget.reasons;
    final record = _record;
    final stale = widget.stale;
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.resultTitle),
          actions: [
            if (record != null && canShare(record, stale))
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: AppStrings.share,
                onPressed: () => _share(record),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.earnedCoins > 0) CoinsEarned(coins: widget.earnedCoins),
            if (record != null) ...[
              _nameRow(record),
              const SizedBox(height: 8),
            ],
            if (stale != null) ...[
              _StaleNotice(stale),
              const SizedBox(height: 12),
            ],
            ResultCard(
              status: result.status,
              title: statusTitle(result.status),
              detail: reasons.isEmpty
                  ? AppStrings.noRiskFound
                  : reasons.join('\n'),
              action: SpeechButton(
                lines: recordSpeech(
                  result.status,
                  record?.speech,
                  stale: stale != null,
                ),
                fresh: widget.fresh,
              ),
            ),
            FreeClaimsList(claims: result.freeClaims),
            // Favoriden çıkarmak her zaman mümkün.
            if (record?.id != null &&
                (record!.favorite || canFavorite(record, stale)))
              _favoriteButton(record),
            for (final note in widget.footnotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  note,
                  style: TextStyle(color: context.colors.textSoft),
                ),
              ),
            Text(
              AppStrings.checkPackage,
              style: TextStyle(color: context.colors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartın üstündeki sarı kutu: eski yeşil sonuca güvenilmemeli.
class _StaleNotice extends StatelessWidget {
  const _StaleNotice(this.reason);

  final StaleReason reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: context.colors.cautionBg,
        shape: context.shape.boxWith(context.colors.caution),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.update, color: context.colors.caution),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.staleTitle,
                  style: TextStyle(
                    color: context.colors.caution,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(switch (reason) {
                  StaleReason.profileChanged => AppStrings.staleProfile,
                  StaleReason.laterScanWorse => AppStrings.staleLaterScan,
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
