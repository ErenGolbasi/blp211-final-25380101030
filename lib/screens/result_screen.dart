// Sonuç sayfası: analiz sonucunu kart olarak ve neden satırlarıyla gösterir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/analysis.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/history_store.dart';
import '../services/result_text.dart';
import '../widgets/free_claims.dart';
import '../widgets/product_name_dialog.dart';
import '../widgets/result_card.dart';
import '../widgets/night_background.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.result,
    required this.reasons,
    this.productName,
    this.footnotes = const [],
    this.unnamedRecordId,
  });

  /// Kayıtlı sonucu olduğu gibi açar; yeniden analiz yapılmaz.
  ResultScreen.record(ScanRecord record, {super.key})
    : result = AnalysisResult(
        status: record.status,
        // Sayfa neden satırlarını hazır alır; bulgular gerekmez.
        findings: const [],
        unreadable: false,
        noSensitivitiesSelected: false,
        freeClaims: record.claims,
      ),
      reasons = record.reasons,
      productName = record.productName,
      footnotes = record.footnotes,
      unnamedRecordId = null;

  final AnalysisResult result;
  final List<String> reasons;

  /// Ürün adı; bilinmiyorsa null.
  final String? productName;

  /// Kaynak ve çeviri notları; her biri ayrı satır.
  final List<String> footnotes;

  /// Yeni kaydedilen ve adı olmayan taramanın geçmiş numarası.
  /// Doluysa sayfa açılınca ürün adı sorulur.
  final String? unnamedRecordId;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late String? _productName = widget.productName;

  @override
  void initState() {
    super.initState();
    // Pencere ancak sayfa çizildikten sonra açılabilir.
    if (widget.unnamedRecordId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askName());
    }
  }

  Future<void> _askName() async {
    if (!mounted) return;
    final userId = AuthService.instance.currentUser!.id;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const ProductNameDialog(),
    );
    if (name == null) return; // Atla: kayıt adsız kalır.
    try {
      await HistoryStore.instance.rename(userId, widget.unnamedRecordId!, name);
      if (!mounted) return;
      setState(() => _productName = name);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final reasons = widget.reasons;
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.resultTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_productName != null) ...[
              Text(
                _productName!,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
            ],
            ResultCard(
              status: result.status,
              title: statusTitle(result.status),
              detail: reasons.isEmpty
                  ? AppStrings.noRiskFound
                  : reasons.join('\n'),
            ),
            FreeClaimsList(claims: result.freeClaims),
            for (final note in widget.footnotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  note,
                  style: const TextStyle(color: AppColors.textSoft),
                ),
              ),
            const Text(
              AppStrings.checkPackage,
              style: TextStyle(color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}
