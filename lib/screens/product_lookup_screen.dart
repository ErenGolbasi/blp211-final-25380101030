// Ürün aranırken bekleme ekranı; bulununca Sonuç sayfasına geçer.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../models/off_product.dart';
import '../models/scan_record.dart';
import '../services/analyzer.dart';
import '../services/auth_service.dart';
import '../services/dictionary_loader.dart';
import '../services/history_store.dart';
import '../services/off_client.dart';
import '../services/product_evaluator.dart';
import '../services/profile_store.dart';
import '../services/result_text.dart';
import '../services/speech_script.dart';
import '../services/translator.dart';
import '../services/wallet_store.dart';
import '../widgets/night_background.dart';
import 'result_screen.dart';

// Arama nasıl bitti: ürün bulunamadı, internet yok ya da hata.
enum LookupEnd { notFound, offline, error }

class ProductLookupScreen extends StatefulWidget {
  const ProductLookupScreen({super.key, required this.barcode});

  final String barcode;

  @override
  State<ProductLookupScreen> createState() => _ProductLookupScreenState();
}

class _ProductLookupScreenState extends State<ProductLookupScreen> {
  String _message = AppStrings.searchingProduct;

  // Ekran hâlâ en üstte mi? Geri basıldıysa sayfa geçişi yapılmaz.
  // `mounted` kontrolünden sonra sorulur.
  bool get _isCurrent => ModalRoute.of(context)!.isCurrent;

  @override
  void initState() {
    super.initState();
    _lookup();
  }

  Future<void> _lookup() async {
    try {
      final product = await OffClient.instance.fetch(widget.barcode);
      if (!mounted || !_isCurrent) return;
      if (product == null) {
        Navigator.of(context).pop(LookupEnd.notFound);
        return;
      }
      final dictionary = await DictionaryLoader.load();
      if (!mounted || !_isCurrent) return;
      final userId = AuthService.instance.currentUser!.id;
      final selected = await ProfileStore.instance.load(userId);
      if (!mounted || !_isCurrent) return;

      // İngilizce metin varsa ve dil paketi yoksa kullanıcıya haber ver.
      if (product.englishText != null) {
        final ready = await _isTranslatorReady();
        if (!mounted || !_isCurrent) return;
        if (!ready) {
          setState(() => _message = AppStrings.downloadingTranslator);
        }
      }

      final evaluator = ProductEvaluator(
        Analyzer(dictionary),
        Translator.instance,
      );
      final evaluation = await evaluator.evaluate(product, selected);
      if (!mounted || !_isCurrent) return;
      if (evaluation == null) {
        Navigator.of(context).pop(LookupEnd.notFound);
        return;
      }

      final result = evaluation.result;
      final reasons = [
        ..._notes(product, evaluation),
        ...reasonLines(result, dictionary),
      ];
      final footnotes = [
        AppStrings.offSource,
        AppStrings.offVolunteers,
        if (evaluation.usedTranslation) AppStrings.translationNote,
      ];
      // Ekranda ne görünecekse geçmişe de o yazılır.
      final record = ScanRecord(
        createdAt: DateTime.now(),
        source: ScanSource.barcode,
        productName: product.name,
        status: result.status,
        reasons: reasons,
        claims: result.freeClaims,
        footnotes: footnotes,
        checkedFor: selected.toList(),
        foundFor: result.foundIds,
        speech: speechLines(
          result,
          // Metin, çeviri ya da alerjen bilgisi eksikse sesli de söylenir.
          incomplete:
              evaluation.translationFailed ||
              evaluation.otherLanguageOnly ||
              evaluation.unknownAllergen ||
              (product.turkishText == null && product.englishText == null),
          unverified: evaluation.unverifiedText,
        ),
        barcode: widget.barcode,
      );
      final recordId = await addToHistory(userId, record);
      // Okunamayan etiket coin kazandırmaz.
      final coins = result.unreadable
          ? 0
          : await earnCoins(userId, barcode: widget.barcode);
      if (!mounted || !_isCurrent) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: result,
            reasons: reasons,
            footnotes: footnotes,
            record: record.copyWith(id: recordId),
            earnedCoins: coins,
          ),
        ),
      );
    } on OffOfflineException {
      if (!mounted || !_isCurrent) return;
      Navigator.of(context).pop(LookupEnd.offline);
    } catch (e) {
      if (kDebugMode) debugPrint('Ürün arama hatası: ${e.runtimeType}');
      if (!mounted || !_isCurrent) return;
      // Ana sayfa hata mesajını gösterir.
      Navigator.of(context).pop(LookupEnd.error);
    }
  }

  // Sorulamazsa "hazır" sayılır; asıl hata çeviri sırasında yakalanır.
  Future<bool> _isTranslatorReady() async {
    try {
      return await Translator.instance.isReady().timeout(
        const Duration(seconds: 5),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Dil paketi sorulamadı: ${e.runtimeType}');
      return true;
    }
  }

  // Sarı sonucun sözlükten gelmeyen nedenleri.
  List<String> _notes(OffProduct product, ProductEvaluation evaluation) {
    final noText = product.turkishText == null && product.englishText == null;
    return [
      if (evaluation.translationFailed) AppStrings.translationFailedLine,
      if (evaluation.otherLanguageOnly)
        AppStrings.otherLanguageLine
      else if (noText)
        AppStrings.noIngredientsTextLine,
      if (evaluation.unverifiedText) AppStrings.unverifiedTextLine,
      if (evaluation.unknownAllergen) AppStrings.unknownAllergenLine,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(_message, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
