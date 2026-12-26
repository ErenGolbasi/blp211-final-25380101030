// Kavisli paketlerde bozuk okunan yazılar: başlık ve alerjen kelimeleri.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/services/analyzer.dart';
import 'package:okibi/services/turkish_text.dart';

void main() {
  final a = Analyzer(
    Dictionary.parse(File('assets/dictionary/tr.json').readAsStringSync()),
  );

  test('bozuk okunan "İçindekiler" başlığı tanınır', () {
    for (final text in [
      'PEPSI KOLA\nONDEİLER SU, ŞEKER, KARBONDİOKSİT', // telefondaki okuma
      'Marka\nİÇİNDEKLİER: su, şeker, tuz',
      'INDEKILER: su, şeker, tuz',
    ]) {
      expect(ingredientsSection(text), isNotNull, reason: text);
    }
  });

  test('başlığa benzeyen başka kelimeler başlık sayılmaz', () {
    for (final text in [
      'Ambalaj üzerindekiler geri dönüştürülür',
      'Dışındakiler hariç',
      'Gönderiler için arayın',
    ]) {
      expect(ingredientsSection(text), isNull, reason: text);
    }
  });

  AnalysisResult scan(String text, String id) =>
      a.analyze(text, {id}, fuzzy: true);

  test('bir harfi bozuk alerjen: sarı ve "net okunamadı"', () {
    final res = scan('İçindekiler: şeker, BUĞDAV, tuz', 'gluten');
    expect(res.status, ResultStatus.caution);
    expect(res.findings.single.kind, FindingKind.unclear);
    expect(res.findings.single.matchedText, 'buğdav (buğday?)');
  });

  test('satır sonunda yarım kalan alerjen yakalanır', () {
    final res = scan(
      'İçindekiler: su, renklendirici (amonyum sülf\nasesülfam K, sukraloz',
      'sulfite',
    );
    expect(res.status, ResultStatus.caution);
    expect(res.findings.single.matchedText, 'sülf (sülfit?)');
  });

  test('benzeyen ama alerjen olmayan kelimeler işaretlenmez', () {
    for (final (text, id) in [
      ('İçindekiler: su, şeker, kafein, tuz', 'milk'), // kazein değil
      ('İçindekiler: bitkisel kaynaklı aroma, tuz, su', 'milk'), // kaymak
      ('İçindekiler: demir sülfat, tuz, şeker', 'sulfite'), // sülfit değil
    ]) {
      expect(scan(text, id).status, ResultStatus.safe, reason: text);
    }
  });

  test('5 harfli alerjende tek yanlış harf: sarı "net okunamadı"', () {
    for (final (word, keyword, id) in [
      ('susan', 'susam', 'sesame'),
      ('bodem', 'badem', 'tree_nuts'),
      ('cevlz', 'ceviz', 'tree_nuts'),
      ('yulat', 'yulaf', 'gluten'),
      ('tahln', 'tahin', 'sesame'),
    ]) {
      final res = scan('İçindekiler: şeker, $word, tuz', id);
      expect(res.status, ResultStatus.caution, reason: word);
      expect(res.findings.single.kind, FindingKind.unclear, reason: word);
      expect(res.findings.single.matchedText, '$word ($keyword?)');
    }
  });

  test('sık geçen kelimeler 5 harflik benzerlikle işaretlenmez', () {
    final all = {for (final s in a.dictionary.sensitivities) s.id};
    for (final word in [
      'tuz', 'su', 'şeker', 'salata', 'deniz', 'hamur', 'bazen', //
      'tahıl', 'tam tahıllı', 'malik asit', 'küçük',
    ]) {
      final res = a.analyze(
        'İçindekiler: su, $word, limon',
        all,
        fuzzy: true,
      );
      expect(res.findings, isEmpty, reason: word);
    }
  });

  test('net okunan alerjen yine kırmızı; bozuk okuma kapalıyken eklenmez', () {
    expect(
      scan('İçindekiler: buğday unu, tuz, su', 'gluten').status,
      ResultStatus.danger,
    );
    expect(
      a.analyze('İçindekiler: şeker, buğdav, tuz', {'gluten'}).status,
      ResultStatus.safe,
    );
  });
}
