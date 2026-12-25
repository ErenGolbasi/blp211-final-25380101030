// Geçmiş sekmesi: hesabın taramaları; arama, filtre, ad düzenleme, silme.
// Dokununca kayıtlı sonuç açılır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_filter.dart';
import '../services/history_store.dart';
import '../services/profile_store.dart';
import '../services/record_check.dart';
import '../widgets/haptics.dart';
import '../widgets/notice_dialog.dart';
import '../widgets/product_name_dialog.dart';
import '../widgets/record_style.dart';
import 'result_screen.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key, this.active = true});

  /// Sekme şu an görünüyor mu?
  final bool active;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final HistoryStore _store = HistoryStore.instance;
  // Bir kez okunur: çıkış yapılırken currentUser boşalır.
  final String _userId = AuthService.instance.currentUser!.id;

  List<ScanRecord>? _records; // null: henüz okunmadı
  bool _loadFailed = false; // Okuma hata verdiyse true.
  Set<String>? _selected; // şimdiki hassasiyetler; null: okunamadı

  final TextEditingController _search = TextEditingController();
  HistoryFilter _filter = HistoryFilter.all;

  @override
  void initState() {
    super.initState();
    // Sekme IndexedStack'te canlı kalır; yeni taramayı depodan haber alır.
    _store.changes.addListener(_load);
    _load();
  }

  @override
  void didUpdateWidget(HistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Profil değişmiş olabilir; eski yeşil sonuçlar yeniden denetlenir.
    if (widget.active && !oldWidget.active) _load();
  }

  @override
  void dispose() {
    _store.changes.removeListener(_load);
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final selected = await loadSelectionsOrNull(_userId);
      final records = await _store.list(_userId);
      if (!mounted) return;
      setState(() {
        _selected = selected;
        _records = records;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      // Liste zaten ekrandaysa gizlenmez; yalnız uyarı çıkar.
      if (_records == null) {
        setState(() => _loadFailed = true);
      } else {
        _showError();
      }
    }
  }

  void _showError() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
  }

  Future<void> _delete(ScanRecord record) async {
    deleteHaptic();
    // Dismissible kuralı: kaydırılan satır listeden hemen çıkmalı.
    setState(() => _records!.removeWhere((r) => r.id == record.id));
    try {
      await _store.delete(_userId, record.id!);
    } catch (_) {
      if (!mounted) return;
      _showError();
      // Önce satırsız ekran çizilsin, sonra kayıt depodan geri gelsin.
      await WidgetsBinding.instance.endOfFrame;
      await _load();
    }
  }

  // Silmeden önce sorulan pencere; yalnız "Sil" true döner.
  Future<bool> _confirmDelete(String title, List<String> messages) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: Icons.delete_outline,
        title: title,
        messages: messages,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.delete),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  // "Tümünü sil": favoriler kalır.
  Future<void> _clearAll() async {
    final confirmed = await _confirmDelete(AppStrings.clearHistoryTitle, const [
      AppStrings.clearHistoryBody,
      AppStrings.clearKeepsSafe,
    ]);
    if (!confirmed || !mounted) return;
    deleteHaptic();
    try {
      await _store.clear(_userId);
    } catch (_) {
      if (mounted) _showError();
    }
  }

  // Satıra basılı tutunca ürünün adı düzenlenir.
  Future<void> _rename(ScanRecord record) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => ProductNameDialog(initialName: record.productName ?? ''),
    );
    if (name == null || !mounted) return;
    try {
      await _store.rename(_userId, record.id!, name);
    } catch (_) {
      if (mounted) _showError();
    }
  }

  StaleReason? _stale(ScanRecord record) =>
      staleReason(record, selected: _selected, all: _records!);

  void _open(ScanRecord record) {
    final stale = _stale(record);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultScreen.record(record, stale: stale),
      ),
    );
  }

  // Tarih; güncelliğini yitiren yeşilde altında "Yeniden tarayın".
  Widget _subtitle(ScanRecord record, StaleReason? stale) {
    final date = AppStrings.dateTime(record.createdAt);
    if (stale == null) return Text(date);
    return Text.rich(
      TextSpan(
        text: '$date\n',
        children: [
          TextSpan(
            text: AppStrings.scanAgain,
            style: TextStyle(color: context.colors.caution),
          ),
        ],
      ),
    );
  }

  // Tek satır; yana kaydırılınca kayıt silinir.
  Widget _row(ScanRecord record) {
    final stale = _stale(record);
    final sourceIcon = Icon(
      record.source == ScanSource.barcode
          ? Icons.qr_code
          : Icons.document_scanner_outlined,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.colors.border),
    );
    return Dismissible(
      key: ValueKey(record.id),
      // Kaydırırken satırın arkasında görünen çöp kutuları.
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: context.colors.dangerBg,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Icons.delete_outline, color: context.colors.danger),
            Icon(Icons.delete_outline, color: context.colors.danger),
          ],
        ),
      ),
      // Favori yanlışlıkla silinmesin diye önce sorulur.
      confirmDismiss: (_) async =>
          !record.favorite ||
          await _confirmDelete(AppStrings.deleteSafeTitle, const [
            AppStrings.deleteSafeBody,
          ]),
      onDismissed: (_) => _delete(record),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ListTile(
          tileColor: context.colors.glass,
          shape: shape,
          leading: Icon(
            Icons.circle,
            color: statusFill(shownStatus(record, stale), context.colors),
            size: 16,
          ),
          title: Text(recordTitle(record)),
          subtitle: _subtitle(record, stale),
          trailing: record.favorite
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star,
                      color: context.colors.cautionFill,
                      semanticLabel: AppStrings.safeProducts,
                    ),
                    const SizedBox(width: 8),
                    sourceIcon,
                  ],
                )
              : sourceIcon,
          onTap: () => _open(record),
          onLongPress: () => _rename(record),
        ),
      ),
    );
  }

  Widget _searchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}), // her harfte liste süzülür
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: AppStrings.searchProduct,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: AppStrings.clearSearch,
                  onPressed: () => setState(_search.clear),
                ),
        ),
      ),
    );
  }

  // Tek seçimli filtreler; dar ekranda yana kayar.
  Widget _filters() {
    const labels = {
      HistoryFilter.all: AppStrings.filterAll,
      HistoryFilter.favorites: AppStrings.safeProducts,
      HistoryFilter.safe: AppStrings.filterSafe,
      HistoryFilter.caution: AppStrings.resultCaution,
      HistoryFilter.danger: AppStrings.resultDanger,
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          for (final MapEntry(key: filter, value: label) in labels.entries)
            ChoiceChip(
              avatar: filter == HistoryFilter.favorites
                  ? Icon(Icons.star, color: context.colors.cautionFill)
                  : null,
              label: Text(label),
              showCheckmark: false,
              selected: _filter == filter,
              onSelected: (_) => setState(() => _filter = filter),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFailed) {
      return const Center(child: Text(AppStrings.unexpectedError));
    }
    final records = _records;
    if (records == null) return const SizedBox.shrink(); // kısa okuma anı
    if (records.isEmpty) {
      return const Center(child: Text(AppStrings.historyEmpty));
    }
    final shown = filterRecords(records, _search.text, _filter);
    final showsAll = _filter == HistoryFilter.all && _search.text.isEmpty;
    // "Tümünü sil" yalnız bütün liste görünürken çıkar; yoksa kullanıcı
    // sadece süzülenlerin silineceğini sanabilir.
    final canClear = showsAll && records.any((record) => !record.favorite);
    final noFavorites =
        _filter == HistoryFilter.favorites &&
        !records.any((record) => record.favorite);
    return Column(
      children: [
        _searchBox(),
        _filters(),
        if (canClear)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _clearAll,
              child: const Text(AppStrings.clearHistory),
            ),
          )
        else
          const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      noFavorites
                          ? AppStrings.noSafeProducts
                          : AppStrings.historyNoMatch,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) => _row(shown[index]),
                ),
        ),
      ],
    );
  }
}
