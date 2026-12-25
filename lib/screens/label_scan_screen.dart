// Etiket okunurken bekleme ekranı; bitince gerçek Sonuç sayfasına geçer.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../models/scan_record.dart';
import '../services/analyzer.dart';
import '../services/auth_service.dart';
import '../services/dictionary_loader.dart';
import '../services/history_store.dart';
import '../services/label_reader.dart';
import '../services/profile_store.dart';
import '../services/reading_merger.dart';
import '../services/result_text.dart';
import '../services/speech_script.dart';
import '../services/wallet_store.dart';
import '../widgets/night_background.dart';
import 'result_screen.dart';

// Tarama nasıl bitti: hata ya da fotoğrafta "İçindekiler" bölümü yok.
enum ScanEnd { error, noIngredients }

class LabelScanScreen extends StatefulWidget {
  const LabelScanScreen({super.key, required this.photo});

  final LabelPhoto photo;

  @override
  State<LabelScanScreen> createState() => _LabelScanScreenState();
}

class _LabelScanScreenState extends State<LabelScanScreen> {
  // Ekran hâlâ en üstte mi? Geri basıldıysa sayfa geçişi yapılmaz.
  // `mounted` kontrolünden sonra sorulur.
  bool get _isCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    try {
      final texts = await LabelReader.instance.readTexts(widget.photo);
      if (!mounted || !_isCurrent) return;
      final dictionary = await DictionaryLoader.load();
      if (!mounted || !_isCurrent) return;
      final userId = AuthService.instance.currentUser!.id;
      final selected = await ProfileStore.instance.load(userId);
      if (!mounted || !_isCurrent) return;
      // Hiçbir okumada "İçindekiler" başlığı yoksa analiz yapılmaz.
      final result = analyzeReadings(Analyzer(dictionary), texts, selected);
      if (result == null) {
        Navigator.of(context).pop(ScanEnd.noIngredients);
        return;
      }
      final reasons = reasonLines(result, dictionary);
      final record = ScanRecord(
        createdAt: DateTime.now(),
        source: ScanSource.label,
        status: result.status,
        reasons: reasons,
        claims: result.freeClaims,
        checkedFor: selected.toList(),
        foundFor: result.foundIds,
        speech: speechLines(result),
      );
      final recordId = await addToHistory(userId, record);
      // Okunamayan etiket coin kazandırmaz.
      final coins = result.unreadable
          ? 0
          : await earnCoins(userId);
      if (!mounted || !_isCurrent) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: result,
            reasons: reasons,
            record: record.copyWith(id: recordId),
            earnedCoins: coins,
          ),
        ),
      );
    } catch (_) {
      if (!mounted || !_isCurrent) return;
      // Ana sayfa hata mesajını gösterir.
      Navigator.of(context).pop(ScanEnd.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const NightBackground(
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(AppStrings.readingLabel),
            ],
          ),
        ),
      ),
    );
  }
}
