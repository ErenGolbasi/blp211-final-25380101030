// Aynı etiketin birden çok okumasını birleştirme.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/services/analyzer.dart';
import 'package:okibi/services/reading_merger.dart';
import 'package:okibi/services/result_text.dart';

void main() {
  final a = Analyzer(
    Dictionary.parse(File('assets/dictionary/tr.json').readAsStringSync()),
  );

  test('hiçbirinde başlık yoksa null', () {
    expect(analyzeReadings(a, ['şeker, tuz', 'marka adı'], {'gluten'}), isNull);
  });

  test('bir okumada görülen alerjen sonuca girer', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, kakao yağı, tuz',
      'İçindekiler: şeker, buğday unu, tuz',
    ], {'gluten'})!;
    expect(res.status, ResultStatus.danger);
    expect(res.findings.length, 1);
  });

  test('biri okunamaz, biri temizse yeşil', () {
    final res = analyzeReadings(a, [
      'xx',
      'İçindekiler: şeker, kakao yağı, tuz',
    ], {'gluten'})!;
    expect(res.status, ResultStatus.safe);
    expect(res.unreadable, isFalse);
  });

  test('aynı bulgu tek satır; net bulgu bozuk okumayı siler', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, buğdav, tuz',
      'İçindekiler: şeker, buğday unu, tuz',
      'İçindekiler: şeker, buğday unu, tuz',
    ], {'gluten'})!;
    expect(res.findings.map((f) => f.matchedText), ['buğday unu']);
  });

  test('kırmızı maddenin "içermez" beyanı listelenmez', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, tuz. Süt içermez.',
      'İçindekiler: şeker, süt tozu, tuz',
    ], {'milk'})!;
    expect(res.status, ResultStatus.danger);
    expect(res.freeClaims, isEmpty);
  });

  // ---- başlığı okunamayan kareler ----

  test('başlıksız karede görülen alerjen sarı "net okunamadı" olur', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, bitkisel yağ, tuz',
      'şeker, bitkisel yağ, süt tozu, tuz',
    ], {'milk'})!;
    expect(res.status, ResultStatus.caution);
    expect(res.findings, [
      const Finding('milk', FindingKind.unclear, 'süt'),
    ]);
  });

  test('başlıksız karedeki "içerebilir" de sarı "net okunamadı" olur', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, kakao, tuz',
      'Eser miktarda süt içerebilir',
    ], {'milk'})!;
    expect(res.status, ResultStatus.caution);
    expect(res.findings.single.kind, FindingKind.unclear);
  });

  test('başlıksız kareden "içermez" beyanı alınmaz', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, kakao, tuz',
      'Domuz içermez',
    ], {'halal'})!;
    expect(res.status, ResultStatus.safe);
    expect(res.freeClaims, isEmpty);
  });

  test('başlıksız karede görülen maddenin "içermez" beyanı listelenmez', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, tuz. Süt içermez.',
      'şeker, süt tozu, tuz',
    ], {'milk'})!;
    expect(res.status, ResultStatus.caution);
    expect(res.freeClaims, isEmpty);
  });

  // ---- yeşil için olumlu kanıt ----

  const unverified = 'İçindekiler metni doğrulanamadı; etiketi yeniden çekin.';
  final both = {'milk', 'gluten'};

  test('sık içindekiler kelimesi okunmadıysa yeşil olmaz', () {
    for (final texts in [
      ['İçindekiler: skr btksl yg tz bgdy nsst emlgtr'],
      ['buğday unu, süt tozu, şeker\nİçindekiler:\nSerin ve kuru yerde saklayınız.'],
    ]) {
      final res = analyzeReadings(a, texts, both)!;
      expect(res.status, isNot(ResultStatus.safe), reason: texts.first);
      expect(
        reasonLines(res, a.dictionary),
        contains(unverified),
        reason: texts.first,
      );
    }
  });

  test('sık kelime okunduysa yeşil kalır ve uyarı yazılmaz', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, kakao yağı, tuz',
    ], both)!;
    expect(res.status, ResultStatus.safe);
    expect(reasonLines(res, a.dictionary), isEmpty);
  });

  // ---- birden çok bulgu ----

  test('tek okumadaki bütün bulgular listelenir', () {
    const text =
        'İçindekiler: buğday unu, arpa maltı, süt tozu, jelatin, '
        'yumurta tozu, tuz';
    final ids = {'gluten', 'vegan'};
    final res = analyzeReadings(a, [text], ids)!;
    expect(res.findings, a.analyze(text, ids, fuzzy: true).findings);
    expect(
      res.findings.map((f) => f.matchedText),
      containsAll(['buğday unu', 'arpa', 'süt', 'jelatin', 'yumurta']),
    );
  });

  test('bir okumada yarım görülen ad, uzun hâliyle tek satır olur', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, buğday, tuz',
      'İçindekiler: şeker, buğday unu, tuz',
    ], {'gluten'})!;
    expect(res.findings.map((f) => f.matchedText), ['buğday unu']);
  });

  test('aynı okumada yan yana duran "bal" ve "balık" ayrı maddedir', () {
    final res = analyzeReadings(a, [
      'İçindekiler: şeker, bal, balık, tuz',
      'İçindekiler: şeker, bal, tuz',
    ], {'vegan'})!;
    expect(res.findings.map((f) => f.matchedText), ['bal', 'balık']);
  });

  test('başlıktan sonra yalnız besin tablosu okunduysa yeşil olmaz', () {
    final res = analyzeReadings(a, [
      'İçindekiler:\nEnerji (kJ/kcal) 2100/500\nYağ 20 g\nTuz 1 g\nŞeker 5 g',
    ], {'milk'})!;
    expect(res.status, ResultStatus.caution);
    expect(res.unverified, isTrue);
  });

  test('kısa liste + besin tablosu yeşil kalır', () {
    final res = analyzeReadings(a, [
      'İçindekiler: Yer fıstığı, tuz\nEnerji (kJ/kcal) 2500/600\nTuz 1 g',
    ], {'milk'})!;
    expect(res.status, ResultStatus.safe);
  });
}
