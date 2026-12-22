// Geçmiş sekmesi: hesabın taramaları; dokununca sonuç açılır, silinebilir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/analysis.dart';
import '../models/result_status.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_store.dart';
import '../widgets/notice_dialog.dart';
import 'result_screen.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final HistoryStore _store = HistoryStore.instance;
  // Bir kez okunur: çıkış yapılırken currentUser boşalır.
  final int _userId = AuthService.instance.currentUser!.id;

  List<ScanRecord>? _records; // null: henüz okunmadı
  bool _loadFailed = false; // Okuma hata verdiyse true.

  @override
  void initState() {
    super.initState();
    // Sekme IndexedStack'te canlı kalır; yeni taramayı depodan haber alır.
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

  // "Tümünü sil": önce onay sorulur.
  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: Icons.delete_outline,
        title: AppStrings.clearHistoryTitle,
        messages: const [AppStrings.clearHistoryBody],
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
    if (confirmed != true || !mounted) return;
    try {
      await _store.clear(_userId);
    } catch (_) {
      if (mounted) _showError();
    }
  }

  // Kayıtlı sonucu olduğu gibi açar; yeniden analiz yapılmaz.
  void _open(ScanRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          result: AnalysisResult(
            status: record.status,
            // Sayfa neden satırlarını hazır alır; bulgular gerekmez.
            findings: const [],
            unreadable: false,
            noSensitivitiesSelected: false,
            freeClaims: record.claims,
          ),
          reasons: record.reasons,
          productName: record.productName,
          footnotes: record.footnotes,
        ),
      ),
    );
  }

  Color _color(ResultStatus status) {
    switch (status) {
      case ResultStatus.safe:
        return AppColors.safe;
      case ResultStatus.caution:
        return AppColors.caution;
      case ResultStatus.danger:
        return AppColors.danger;
    }
  }

  // Satır başlığı: ürün adı; ad yoksa taramanın türü.
  String _title(ScanRecord record) {
    final name = record.productName;
    if (name != null) return name;
    return record.source == ScanSource.barcode
        ? AppStrings.barcodeProduct
        : AppStrings.labelPhoto;
  }

  // Tek satır; yana kaydırılınca kayıt silinir.
  Widget _row(ScanRecord record) {
    return Dismissible(
      key: ValueKey(record.id),
      // Kaydırırken satırın arkasında görünen çöp kutuları.
      background: Container(
        color: AppColors.dangerBg,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Icons.delete_outline, color: AppColors.danger),
            Icon(Icons.delete_outline, color: AppColors.danger),
          ],
        ),
      ),
      onDismissed: (_) => _delete(record),
      child: ListTile(
        leading: Icon(Icons.circle, color: _color(record.status), size: 16),
        title: Text(_title(record)),
        subtitle: Text(AppStrings.dateTime(record.createdAt)),
        trailing: Icon(
          record.source == ScanSource.barcode
              ? Icons.qr_code
              : Icons.document_scanner_outlined,
        ),
        onTap: () => _open(record),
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
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _clearAll,
            child: const Text(AppStrings.clearHistory),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: records.length,
            itemBuilder: (context, index) => _row(records[index]),
          ),
        ),
      ],
    );
  }
}
