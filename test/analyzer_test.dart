import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/services/analyzer.dart';

void main() {
  final dict =
      Dictionary.parse(File('assets/dictionary/tr.json').readAsStringSync());
  final a = Analyzer(dict);
  AnalysisResult r(String text, Set<String> ids) => a.analyze(text, ids);

  List<Finding> of(AnalysisResult res, String id) =>
      res.findings.where((f) => f.sensitivityId == id).toList();

  test('buğday unu kesin gluten', () {
    final res = r('İçindekiler: buğday unu, şeker, tuz.', {'gluten'});
    expect(res.status, ResultStatus.danger);
    expect(res.findings,
        contains(const Finding('gluten', FindingKind.definite, 'buğday unu')));
  });

  test('eser miktarda süt içerebilir -> sarı', () {
    final res = r('Şeker, un, kakao. Eser miktarda süt içerebilir.', {'lactose'});
    expect(res.status, ResultStatus.caution);
    expect(res.findings,
        [const Finding('lactose', FindingKind.trace, 'süt')]);
  });

  test('olumsuzluk', () {
    expect(r('glutensiz kek tozu, şeker, kakao', {'gluten'}).status,
        ResultStatus.safe);
    expect(r('Gluten içermez. Şeker, kakao, tuz.', {'gluten'}).status,
        ResultStatus.safe);
    expect(
        r('Ürün gluten ve laktoz içermez. Şeker, kakao.', {'gluten', 'lactose'})
            .status,
        ResultStatus.safe);
  });

  test('buğday unu içerir, süt içermez', () {
    final res = r('Buğday unu içerir, süt içermez.', {'gluten', 'lactose'});
    expect(res.status, ResultStatus.danger);
    expect(of(res, 'gluten').any((f) => f.kind == FindingKind.definite), isTrue);
    expect(of(res, 'lactose'), isEmpty);
  });

  test('okunamayan metin', () {
    for (final t in ['', 'x1']) {
      final res = r(t, {'gluten'});
      expect(res.status, ResultStatus.caution);
      expect(res.unreadable, isTrue);
    }
  });

  test('sütlü / sütun', () {
    expect(r('sütlü çikolata, şeker, kakao yağı', {'lactose'}).status,
        ResultStatus.danger);
    expect(r('sütun şeklinde paketlenmiş şeker ve tuz', {'lactose'}).status,
        ResultStatus.safe);
  });

  test('ASCII ve büyük harf', () {
    expect(r('BUGDAY UNU, SEKER, TUZ', {'gluten'}).status, ResultStatus.danger);
    expect(r('sut tozu, seker, kakao', {'lactose'}).status, ResultStatus.danger);
  });

  test('E kodları', () {
    final v = r('şeker, E 471, kakao, tuz', {'vegan'});
    expect(v.status, ResultStatus.caution);
    expect(v.findings, [const Finding('vegan', FindingKind.suspicious, 'e471')]);
    expect(r('şeker, E-102, su, tuz', {'azo_dyes'}).status, ResultStatus.danger);
    expect(r('su, tuz, E621, şeker', {'msg'}).status, ResultStatus.danger);
  });

  test('E kod listesi ve tam kod eşleşmesi', () {
    final res = r('Şeker, E-471, E-472, tuz.', {'vegan'});
    expect(res.findings, [
      const Finding('vegan', FindingKind.suspicious, 'e471'),
      const Finding('vegan', FindingKind.suspicious, 'e472'),
    ]);
    final res2 = r('kod e4710 şeker tuz', {'vegan'});
    expect(res2.findings, isEmpty);
  });

  test('başka hassasiyet seçiliyse bulgu yok', () {
    expect(r('buğday unu, şeker, tuz', {'lactose'}).status, ResultStatus.safe);
  });

  test('domuz jelatini ve jelatin', () {
    final res = r('domuz jelatini, şeker, su', {'halal'});
    expect(res.status, ResultStatus.danger);
    expect(of(res, 'halal').length, 1);
    expect(of(res, 'halal').first.kind, FindingKind.definite);
    final res2 = r('jelatin, şeker, su, tuz', {'halal'});
    expect(res2.status, ResultStatus.caution);
    expect(of(res2, 'halal').first.kind, FindingKind.suspicious);
  });

  test('içerebilir cümlesi tümü sarı', () {
    final res = r('Süt, fındık içerebilir. Şeker, kakao.', {'lactose'});
    expect(res.status, ResultStatus.caution);
    expect(of(res, 'lactose').first.kind, FindingKind.trace);
  });

  test('içindekiler + içerebilir aynı cümlede', () {
    final res = r('İçindekiler: buğday unu, şeker, eser miktarda süt içerebilir',
        {'gluten', 'lactose'});
    expect(res.status, ResultStatus.danger);
    expect(res.findings,
        contains(const Finding('gluten', FindingKind.definite, 'buğday unu')));
    expect(res.findings,
        contains(const Finding('lactose', FindingKind.trace, 'süt')));
  });

  test('hassasiyet seçilmemiş', () {
    final empty = r('', {});
    expect(empty.status, ResultStatus.caution);
    expect(empty.unreadable, isTrue);
    final ok = r('şeker, kakao, tuz, su', {});
    expect(ok.status, ResultStatus.safe);
    expect(ok.noSensitivitiesSelected, isTrue);
  });

  test('deterministik', () {
    const t = 'İçindekiler: buğday unu, şeker, eser miktarda süt içerebilir';
    expect(r(t, {'gluten', 'lactose'}), equals(r(t, {'gluten', 'lactose'})));
  });

  test('satır sonu, büyük harf, parantez, tekrar', () {
    final nl = r('Şeker, kakao. Eser miktarda\nsüt içerebilir.', {'lactose'});
    expect(nl.status, ResultStatus.caution);
    expect(nl.findings, [const Finding('lactose', FindingKind.trace, 'süt')]);
    expect(r('İÇİNDEKİLER: BUĞDAY UNU, ŞEKER', {'gluten'}).status,
        ResultStatus.danger);

    final res = r('un (buğday), süt tozu(%2), şeker', {'gluten', 'lactose'});
    expect(res.status, ResultStatus.danger);
    expect(res.findings,
        contains(const Finding('gluten', FindingKind.definite, 'buğday')));
    expect(
        of(res, 'lactose').any((f) =>
            f.kind == FindingKind.definite && f.matchedText.startsWith('süt')),
        isTrue);

    final rep = r('süt, şeker, süt tozu, süt', {'lactose'});
    final texts = rep.findings.map((f) => '${f.kind}${f.matchedText}').toList();
    expect(texts.toSet().length, texts.length);
  });

  test('ondalık nokta cümleyi bölmez', () {
    final res = r(
        'İçindekiler: kakao (%10.5), buğday unu, şeker, eser miktarda süt içerebilir',
        {'gluten', 'lactose'});
    expect(res.status, ResultStatus.danger);
    expect(res.findings,
        contains(const Finding('gluten', FindingKind.definite, 'buğday unu')));
    expect(res.findings,
        contains(const Finding('lactose', FindingKind.trace, 'süt')));
  });

  test('5000 karakter hızlı', () {
    final text = List.filled(400, 'buğday unu, şeker,').join(' ');
    final sw = Stopwatch()..start();
    r(text.substring(0, 5000),
        {'gluten', 'lactose', 'vegan', 'halal', 'msg', 'azo_dyes'});
    sw.stop();
    expect(sw.elapsedMilliseconds, lessThan(200));
  });

  group('describeFinding', () {
    test('kesin, iz ve şüpheli cümleleri', () {
      expect(
          AppStrings.describeFinding(
              const Finding('gluten', FindingKind.definite, 'buğday unu'),
              'gluten içerir'),
          'Buğday unu: gluten içerir.');
      expect(
          AppStrings.describeFinding(
              const Finding('lactose', FindingKind.trace, 'süt'), 'x'),
          'Süt: eser miktarda bulunabilir (Laktoz).');
      expect(
          AppStrings.describeFinding(
              const Finding('halal', FindingKind.suspicious, 'jelatin'), 'x'),
          'Jelatin: kaynağı belirtilmemiş, Helal için uygun olmayabilir.');
    });

    test('Türkçe büyük harf: ı -> I, i -> İ', () {
      expect(
          AppStrings.describeFinding(
              const Finding('gluten', FindingKind.definite, 'ıhlamur'), 'd'),
          'Ihlamur: d.');
      expect(
          AppStrings.describeFinding(
              const Finding('gluten', FindingKind.definite, 'irmik'), 'd'),
          'İrmik: d.');
    });
  });

  group('son inceleme düzeltmeleri', () {
    ResultStatus st(String t, Set<String> ids) => r(t, ids).status;

    test('C1: olumsuzluk başka bir şeyi kapsıyorsa eşleşmeyi silmez', () {
      expect(st('İçindekiler: şeker, tereyağı\nKoruyucu içermez', {'lactose'}),
          ResultStatus.danger);
      expect(st('Şeker, buğday unu\nKatkı maddesi içermez', {'gluten'}),
          ResultStatus.danger);
      expect(st('Şeker, süt tozu\nGluten içermez', {'lactose'}),
          ResultStatus.danger);
      expect(st('Sütlü çikolata koruyucu içermez', {'lactose'}),
          ResultStatus.danger);
      expect(st('Ürün gluten ve laktoz içermez. Şeker, kakao.',
              {'gluten', 'lactose'}),
          ResultStatus.safe);
    });

    test('C2: istisna Türkçe harfli karşılaştırılır', () {
      expect(st('Keçi sütünden yapılmıştır. Tuz, maya.', {'lactose'}),
          ResultStatus.danger);
      expect(st('Keçi sütün, şeker, tuz', {'lactose'}), ResultStatus.danger);
      expect(st('sütun şeklinde kesilmiş, şeker, tuz', {'lactose'}),
          ResultStatus.safe);
    });

    test('I1: önek çakışması istisnaları', () {
      const veg = {'vegan', 'vegetarian'};
      expect(st('Siyah zeytin, su, tuz (salamura)', veg), ResultStatus.safe);
      expect(st('Baldo pirinç, su, tuz', {'vegan'}), ResultStatus.safe);
      expect(st('Balzamik sirke, su, tuz', {'vegan'}), ResultStatus.safe);
      expect(st('hindiba, su, tuz, şeker', veg), ResultStatus.safe);
      expect(st('arpacık soğan, su, tuz', {'gluten'}), ResultStatus.safe);
      expect(st('hindistan cevizi sütü, şeker, su', {'lactose', 'vegan'}),
          ResultStatus.safe);
      expect(st('kakao tereyağı, şeker, kakao kitlesi', {'lactose', 'vegan'}),
          ResultStatus.safe);
    });

    test('I2: çapraz bulaşma iz sayılır', () {
      final res = r('Bu ürün fındık, süt ve susam kullanılan tesislerde üretilmiştir.',
          {'lactose'});
      expect(res.status, ResultStatus.caution);
      expect(res.findings, [const Finding('lactose', FindingKind.trace, 'süt')]);
      expect(st('Şeker, kakao. Gluten içermeyen tesiste üretilmiştir.', {'gluten'}),
          ResultStatus.safe);
    });

    test('I3: işaretsiz metinde iz bölgesi satırdan başlar', () {
      final res = r('Buğday unu, şeker, kakao\nEser miktarda süt içerebilir',
          {'gluten', 'lactose'});
      expect(res.status, ResultStatus.danger);
      expect(of(res, 'gluten'),
          [const Finding('gluten', FindingKind.definite, 'buğday unu')]);
      expect(of(res, 'lactose'),
          [const Finding('lactose', FindingKind.trace, 'süt')]);
      final res2 = r('Süt, fındık içerebilir. Şeker, kakao.', {'lactose'});
      expect(res2.status, ResultStatus.caution);
      expect(res2.findings, [const Finding('lactose', FindingKind.trace, 'süt')]);
    });

    test('M1: belirtilmiş kaynaklı un ve lesitin', () {
      expect(st('mısır unu, şeker, tuz', {'gluten'}), ResultStatus.safe);
      expect(st('ayçiçek lesitini, şeker, kakao', {'egg', 'soy'}),
          ResultStatus.safe);
      expect(st('soya lesitini, şeker, kakao', {'soy'}), ResultStatus.danger);
    });
  });

  // Tarım ve Orman Bakanlığı / Gıda Etiketleme Yönetmeliği Ek-1'deki
  // 14 alerjenden bu sürümdeki hassasiyetlere girenler.
  group('yönetmelik alerjen listesi', () {
    ResultStatus st(String t, Set<String> ids) => r(t, ids).status;

    test('gluten içeren tahıllar: kamut, spelt, siyez', () {
      expect(st('kamut unu, şeker, tuz', {'gluten'}), ResultStatus.danger);
      expect(st('spelt unu, şeker, tuz', {'gluten'}), ResultStatus.danger);
      expect(st('siyez bulguru, su, tuz', {'gluten'}), ResultStatus.danger);
    });

    test('sert kabuklu meyveler', () {
      for (final text in [
        'pikan cevizi, şeker, tuz',
        'macadamia, şeker, tuz',
        'brezilya fındığı, şeker, tuz',
        'Sert kabuklu meyveler, şeker, tuz',
      ]) {
        expect(st(text, {'tree_nuts'}), ResultStatus.danger, reason: text);
      }
      // "Sert kabuklu" balık/kabuklu deniz ürünü sayılmaz.
      expect(st('Sert kabuklular, şeker, tuz', {'fish_shellfish'}),
          ResultStatus.safe);
    });

    test('kestane yasal listede yok: sarı', () {
      expect(st('kestane püresi, şeker, su', {'tree_nuts'}),
          ResultStatus.caution);
      expect(st('su kestanesi, şeker, tuz', {'tree_nuts'}), ResultStatus.safe);
    });

    test('kabuklular ve yumuşakçalar', () {
      for (final text in [
        'Kabuklular ve ürünleri, tuz, su',
        'salyangoz, tuz, su, sarımsak',
        'deniz tarağı, tuz, su, limon',
        'Yumuşakçalar, tuz, su, limon',
      ]) {
        expect(st(text, {'fish_shellfish'}), ResultStatus.danger, reason: text);
      }
    });
  });

  group('içermez: cümle analizi', () {
    void safe(String text, Set<String> ids, [List<String>? claims]) {
      final res = r(text, ids);
      expect(res.status, ResultStatus.safe, reason: text);
      expect(res.findings, isEmpty, reason: text);
      if (claims != null) expect(res.freeClaims, claims, reason: text);
    }

    void danger(String text, Set<String> ids) =>
        expect(r(text, ids).status, ResultStatus.danger, reason: text);

    test('domuz kaynaklı hiçbir bileşen içermez', () {
      safe('Domuz kaynaklı hiçbir bileşen içermez.', {'halal'},
          ['domuz kaynaklı hiçbir bileşen']);
      safe('Domuz kaynaklı\nhiçbir bileşen içermez.', {'halal'});
    });

    test('virgül ve bağlaçla sayılan her madde', () {
      safe('Domuz, alkol ve koruyucu içermez.', {'halal'},
          ['domuz', 'alkol', 'koruyucu']);
      safe('Domuz ve domuz türevi katkı maddesi içermez.', {'halal'});
      safe('Ürünümüzde alkol ve domuz kaynaklı madde bulunmamaktadır.',
          {'halal'});
      safe('Gluten, laktoz ve yumurta içermez.', {'gluten', 'lactose', 'egg'},
          ['gluten', 'laktoz', 'yumurta']);
      final res = r('DOMUZ, ALKOL VE JELATİN İÇERMEZ.', {'halal'});
      expect(res.status, ResultStatus.safe);
      expect(res.freeClaims.length, 3);
    });

    test('başka olumsuzluk ifadeleri', () {
      safe('Alkol ihtiva etmez.', {'halal'});
      safe('Domuz yağı kullanılmamıştır.', {'halal', 'vegan'});
    });

    test('listeyle birleşmiş cümlede virgülün ötesine geçilmez', () {
      danger('İçindekiler: süt tozu, şeker, koruyucu içermez', {'lactose'});
      danger('İçindekiler: şeker, süt tozu. Koruyucu içermez.', {'lactose'});
      danger('İçindekiler: tereyağı katkı maddesi içermez', {'lactose'});
      danger('İçindekiler: un (bitk. yağ), süt tozu, koruyucu içermez',
          {'lactose'});
      danger('İçindekiler: şeker, süt, gluten içermez', {'lactose'});
      danger('İçindekiler: domuz jelatini. Domuz yağı içermez.', {'halal'});
    });

    test('tanımadığı kelimede ve ayraçsız maddede durur', () {
      danger('Şeker, süt\nGluten içermez', {'lactose'});
      danger('Süt tozu, gluten içermez', {'lactose'});
    });

    test('% geçen cümle liste sayılır', () {
      danger('Şeker %40, süt, gluten içermez', {'lactose'});
    });

    test('OCR başlığı yanlış okusa da cümle liste sayılır', () {
      danger('lçindekiler: şeker, süt, koruyucu içermez', {'lactose'});
      danger('1çindekiler: şeker, süt, koruyucu içermez', {'lactose'});
      danger('|çindekiler: şeker, süt, koruyucu içermez', {'lactose'});
      // ":" yerine ";" ya da "." okunursa başlık listeden kopmaz.
      danger('İçindekiler; şeker, süt, koruyucu içermez', {'lactose'});
      danger('İçindekiler. Süt, koruyucu içermez', {'lactose'});
    });

    test('"ya da", "ne de" beyana karışmaz', () {
      safe('Gluten ya da laktoz içermez.', {'gluten', 'lactose'},
          ['gluten', 'laktoz']);
      safe('Ne domuz ne de alkol içermez.', {'halal'}, ['domuz', 'alkol']);
    });

    test('"domuz eti", "buğday gluteni" gibi ikili adlar tek maddedir', () {
      safe('Domuz eti içermez.', {'halal', 'vegan', 'vegetarian'});
      safe('Domuz ve domuz ürünleri içermez.',
          {'halal', 'vegan', 'vegetarian'});
      safe('Buğday gluteni içermez.', {'gluten'});
      safe('Soya lesitini içermez.', {'soy'});
      safe('Süt proteini içermez.', {'lactose', 'vegan'});
      safe('Süt yağı içermez.', {'lactose', 'vegan'});
      danger('İçindekiler: domuz eti, tuz', {'halal'});
    });

    test('ek yalnızca takıldığı kelimeyi olumsuzlar', () {
      danger('İçindekiler: şeker, süt, yağsız kakao', {'lactose'});
      danger('İçindekiler: süt (yağsız), şeker', {'lactose', 'vegan'});
      danger('İçindekiler: buğday, glutensiz yulaf', {'gluten'});
    });

    test('ikili ifadenin ilk kelimesindeki ek de görülür', () {
      for (final text in [
        'Sütsüz ürün. Şeker, kakao, tuz.',
        'Glutensiz ve sütsüz ürün, şeker, kakao.',
        'Sütsüz ürünler serisi',
        'Sütsüz protein bar',
      ]) {
        safe(text, {'gluten', 'lactose', 'vegan'});
      }
    });

    test('yalnız bağ kelimesinden oluşan parça öncekine eklenir', () {
      safe('Domuz ve türevleri içermez.', {'halal'}, ['domuz ve türevleri']);
      safe('Türevleri içermez, şeker ve tuz.', {'halal'}, []);
    });

    test('"içermeyen" beyan üretmez', () {
      safe('Şeker, kakao. Gluten içermeyen tesiste üretilmiştir.', {'gluten'},
          []);
    });

    test('yarım okunan başlık da başlıktır', () {
      for (final text in [
        'İçindekile: şeker, süt, koruyucu içermez',
        'İçindekilcr: şeker, süt, koruyucu içermez',
        'İçindekilen şeker, süt, koruyucu içermez',
        'İçindekil er: şeker, süt, koruyucu içermez',
        'İçindekile; süt, koruyucu içermez',
      ]) {
        danger(text, {'lactose'});
      }
    });

    test('yarım başlıkta iz bölgesi virgülden başlar', () {
      danger('İçindekile: buğday unu, şeker, eser miktarda süt içerebilir',
          {'gluten'});
    });

    test('"hiçbir şekilde" önceki maddeye bağ kurmaz', () {
      danger('İçindekiler: şeker, süt\nHiçbir katkı maddesi içermez.',
          {'lactose'});
      danger('İçindekiler: domuz jelatini\nHiçbir yapay renklendirici içermez',
          {'halal'});
      danger('İçindekiler: yumurta Hiçbir şekilde koruyucu içermez', {'egg'});
      danger('İçindekiler: süt, soya\nHiç koruyucu içermez', {'lactose'});
      safe('Gluten hiçbir şekilde içermez.', {'gluten'});
      safe('Hiçbir şekilde domuz kullanılmamıştır.', {'halal'});
    });

    test('cümle başına ulaşılamazsa virgülün ötesi olumsuzlanmaz', () {
      danger(
          'İçindekiler: Hamur: un, su. Dolgu: şeker, süt, koruyucu içermez',
          {'lactose'});
      danger(
          'İçindekiler: buğday unu, emülg. (soya lesitini), şeker, süt, koruyucu içermez',
          {'lactose'});
      danger('İçindekiler: un, tuz maks. 1,5, yumurta, koruyucu içermez',
          {'egg'});
      // Yalnız "içermez"in kendi bölümündekiler beyan sayılır.
      expect(r('Dolgu: şeker, süt, koruyucu içermez', {}).freeClaims,
          ['koruyucu']);
    });

    test('katkı kısaltmalarının noktası cümle bölmez', () {
      for (final short in [
        'emülg', 'emül', 'maks', 'stab', 'kıv', 'art', //
        'kor', 'ant', 'reg', 'düz', 'lez',
      ]) {
        danger('İçindekiler: şeker, $short. süt, koruyucu içermez',
            {'lactose'});
      }
    });

    test('kısaltma tam kelime olmalı', () {
      danger('İçindekiler: un, yoğurt. Gluten içermez', {'lactose'});
      // "şart" içindeki "art" kısaltma değildir: cümle bölünür.
      safe('Serin yerde saklanması şart. Domuz, alkol içermez.', {'halal'});
    });

    test('özne sözcükleri ve önceki "içermez" cümle başı sayılır', () {
      safe('Ürünümüz domuz, alkol ve koruyucu içermez.', {'halal'},
          ['domuz', 'alkol', 'koruyucu']);
      safe('Bu üründe hiçbir şekilde domuz, alkol yoktur.', {'halal'});
      safe('Gluten içermez, domuz, alkol ihtiva etmez, süt içermez.',
          {'gluten', 'halal', 'lactose'});
    });

    test('süt ürünleri tek maddedir', () {
      safe('Süt ve süt ürünleri içermez.', {'lactose', 'vegan'},
          ['süt', 'süt ürünleri']);
    });

    test('beyan "bu ürün" ile başlamaz', () {
      safe('Bu ürün koruyucu içermez.', {}, ['koruyucu']);
    });

    test('beyan rengi etkilemez, seçimden bağımsızdır', () {
      safe('Gluten içermez. Şeker, kakao.', {}, ['gluten']);
    });

    test('beyanlar tekrarsız ve metin sırasıyla', () {
      expect(
          r('Alkol içermez. Domuz ve alkol içermez.', {}).freeClaims,
          ['alkol', 'domuz']);
    });

    test('freeClaims eşitliğe dahil', () {
      AnalysisResult res(List<String> claims) => AnalysisResult(
            status: ResultStatus.safe,
            findings: const [],
            unreadable: false,
            noSensitivitiesSelected: false,
            freeClaims: claims,
          );
      expect(res(['domuz']), res(['domuz']));
      expect(res(['domuz']).hashCode, res(['domuz']).hashCode);
      expect(res(['domuz']), isNot(res(['alkol'])));
      expect(res(['domuz']), isNot(res([])));
    });
  });

  group('içermez: son inceleme (6c)', () {
    void expectStatus(String text, String id, ResultStatus status) =>
        expect(r(text, {id}).status, status, reason: text);

    test('C1: yürüyüş kapanan parantezde durur', () {
      expectStatus(
          'İçindekiler: şeker, bitkisel yağ, emülgatör (soya kaynaklı)\nKoruyucu içermez.',
          'soy',
          ResultStatus.danger);
      expectStatus(
          'İçindekiler: şeker, kakao, aroma (süt kaynaklı)\nKatkı maddesi içermez',
          'lactose',
          ResultStatus.danger);
      expectStatus(
          'İçindekiler: un, kıvam arttırıcı (buğday kaynaklı)\nHiçbir koruyucu içermez',
          'gluten',
          ResultStatus.danger);
      expectStatus(
          'İçindekiler: şeker, jelatin (domuz kaynaklı)\nKoruyucu içermez',
          'halal',
          ResultStatus.danger);
    });

    test('C1: köşeli parantez ve parantezi aşan ikili ad', () {
      expectStatus(
          'İçindekiler: şeker, emülgatör [soya kaynaklı]\nKoruyucu içermez',
          'soy',
          ResultStatus.danger);
      expectStatus('İçindekiler: şeker, aroma (süt) yağ içermez', 'lactose',
          ResultStatus.danger);
    });

    test('C2: sözlükte de olan genel ad arkadaki ada katılmaz', () {
      expectStatus('İçindekiler: su, şeker, sitrik asit, aroma\nKoruyucu içermez',
          'halal', ResultStatus.caution);
      expectStatus('İçindekiler: su, şeker, renklendirici\nKoruyucu içermez',
          'azo_dyes', ResultStatus.caution);
      expectStatus('Koruyucu ve renklendirici içermez.', 'azo_dyes',
          ResultStatus.safe);
      expectStatus(
          'Yapay renklendirici içermez.', 'azo_dyes', ResultStatus.safe);
    });

    test('I1: ";" içindekiler listesini bitirmez', () {
      expectStatus(
          'İçindekiler: çikolata (şeker, kakao); süt, yumurta, koruyucu içermez',
          'lactose',
          ResultStatus.danger);
      expectStatus('İçindekiler: un; şeker; süt, koruyucu içermez', 'lactose',
          ResultStatus.danger);
    });

    test('I2: listede ikili ad iki satıra yayılmaz', () {
      expectStatus('İçindekiler: şeker, kakao, süt\nYağ içermez', 'lactose',
          ResultStatus.danger);
      expectStatus('İçindekiler: şeker, süt\nÜrünümüzde bulunmaz', 'lactose',
          ResultStatus.danger);
    });

    test('I3: yüklem ("ürünüdür") yürüyüşü durdurur', () {
      const text = 'İçindekiler: şeker, kakao. Süt ürünüdür, gluten içermez.';
      expectStatus(text, 'lactose', ResultStatus.danger);
      expect(r(text, {}).freeClaims, ['gluten']);
    });

    test('I4: yarım kalan beyan yazılmaz', () {
      for (final text in [
        'Belirtilenler dışında katkı maddesi içermez.',
        'Nitrit içeren katkı maddesi içermez.',
        'Sentetik boya içermez.',
        'Kanserojen madde içermez.',
        'Şeker ilavesi yoktur.',
        'Bitkisel kaynaklı aroma içermez.',
        'Sentetik boya ve türevleri içermez.',
      ]) {
        expect(r(text, {}).freeClaims, isEmpty, reason: text);
      }
    });

    test('I4: tam olan beyan yazılır', () {
      expect(r('Süt içerir ama gluten içermez.', {}).freeClaims, ['gluten']);
      expect(r('Bu ürün koruyucu içermez.', {}).freeClaims, ['koruyucu']);
      expect(r('İçindekiler: şeker, kakao\nKoruyucu içermez', {}).freeClaims,
          ['koruyucu']);
      // Yalnız en soldaki parça yarımdır.
      expect(r('Sentetik boya ve gluten içermez.', {}).freeClaims, ['gluten']);
    });

    test('"vit." kısaltması cümle bölmez', () {
      expectStatus('İçindekiler: şeker, vit. süt, koruyucu içermez', 'lactose',
          ResultStatus.danger);
    });
  });

  group('ingredientsSection', () {
    test('başlıktan öncesini atar', () {
      expect(ingredientsSection('Marka X\nİçindekiler: buğday unu, şeker'),
          'İçindekiler: buğday unu, şeker');
    });

    test('büyük harf ve OCR yanlış okumaları da başlık sayılır', () {
      for (final text in [
        'ICINDEKILER: SUT TOZU',
        'lçindekiler: süt',
        '1çindekiler: süt',
        'içindekiler süt',
      ]) {
        expect(ingredientsSection(text), text, reason: text);
      }
    });

    test('başlık yoksa null', () {
      for (final text in [
        'Dışındakiler hariç',
        'Maçindekiler hariç şeker',
        'Barkod 8690504158912 Üretim yeri Ankara',
        '',
      ]) {
        expect(ingredientsSection(text), isNull, reason: text);
      }
    });

    test('marka adındaki süt sayılmaz', () {
      final section = ingredientsSection('Sütlü Lezzet\nİçindekiler: şeker, kakao');
      expect(r(section!, {'lactose'}).status, ResultStatus.safe);
    });
  });

  group('İngilizce beyanlar ve alerjen adları', () {
    void expectStatus(String text, Set<String> ids, ResultStatus status) =>
        expect(r(text, ids).status, status, reason: text);

    test('"içermez" beyanları kırmızı yapmaz', () {
      for (final text in [
        "Doesn't contain any pork derivatives.",
        "DOESN'T CONTAIN ANY PORK DERIVATIVES.",
        'doesnt contain any pork derivatives',
        'Does not contain pork or alcohol.',
        'Contains no pork, alcohol, gelatin.',
        'This product is pork free and alcohol-free.',
        'İçindekiler: şeker, kakao, domuz kaynaklı bileşen içermez\n'
            "Doesn't contain any pork derivatives",
      ]) {
        expectStatus(text, {'halal'}, ResultStatus.safe);
      }
      expectStatus(
          'This product is gluten free.', {'gluten'}, ResultStatus.safe);
      expectStatus('Free from milk and egg.', {'lactose', 'egg'},
          ResultStatus.safe);
    });

    test('beyanlar Türkçeye çevrilerek listelenir', () {
      expect(r('Does not contain pork, alcohol or gelatin.', {}).freeClaims,
          ['domuz', 'alkol', 'jelatin']);
      expect(r("Doesn't contain any pork derivatives.", {}).freeClaims,
          ['domuz türevi']);
      expect(
          r('Contains no artificial colours or preservatives.', {}).freeClaims,
          ['yapay renklendirici', 'koruyucu']);
      expect(r('Recipe with no added sugar.', {}).freeClaims, ['ilave şeker']);
    });

    test('İngilizce alerjen adları bulunur ve çevirisiyle yazılır', () {
      final res = r('Contains: milk, sugar, salt.', {'lactose'});
      expect(res.status, ResultStatus.danger);
      expect(res.findings, [
        const Finding('lactose', FindingKind.definite, 'milk (süt)'),
      ]);
      expectStatus('MILK POWDER, SUGAR, SALT', {'lactose'}, ResultStatus.danger);
      expectStatus('Roasted peanuts, salt.', {'peanut'}, ResultStatus.danger);
      expectStatus('Wheat flour, salt, water.', {'gluten'}, ResultStatus.danger);
      expectStatus('Contains gelatin and sugar.', {'halal'},
          ResultStatus.caution);
    });

    test('emin olunamayan yerde beyan sayılmaz', () {
      expectStatus('Contains no preservatives, milk, sugar, wheat flour.',
          {'lactose'}, ResultStatus.danger);
      expectStatus('Contains no preservatives milk powder.', {'lactose'},
          ResultStatus.danger);
      expectStatus('Contains no alcohol\nmilk chocolate', {'lactose'},
          ResultStatus.danger);
      expectStatus('Does not contain pork. Contains milk.', {'lactose'},
          ResultStatus.danger);
      // İngilizce beyan Türkçe maddeyi silmez.
      expectStatus('İçindekiler: contains no alcohol süt, şeker', {'lactose'},
          ResultStatus.danger);
      expectStatus('Chocolate milk free range eggs', {'lactose'},
          ResultStatus.danger);
    });

    test('benzer görünen adlar alerjen sayılmaz', () {
      expectStatus('Coconut milk, sugar, salt.', {'lactose'}, ResultStatus.safe);
      expectStatus('Peanut butter, sugar, salt.', {'lactose'},
          ResultStatus.safe);
      expectStatus('Nutmeg, salt, pepper.', {'tree_nuts'}, ResultStatus.safe);
      expectStatus(
          'Sugar, cream of tartar, salt.', {'lactose'}, ResultStatus.safe);
      expectStatus('Soyulmuş domates, tuz, su.', {'soy'}, ResultStatus.safe);
    });

    test('"may contain" sarı', () {
      final res = r('Sugar, salt. May contain milk.', {'lactose'});
      expect(res.status, ResultStatus.caution);
      expect(res.findings.single.kind, FindingKind.trace);
    });
  });

  test('"İçindekiler" başlığının harfleri sayılmaz', () {
    for (final text in [
      'İçindekiler: n/a',
      'İçindekiler: yok yok',
      'İçindekiler: x y',
    ]) {
      final res = r(text, {'lactose'});
      expect(res.status, ResultStatus.caution, reason: text);
      expect(res.unreadable, isTrue, reason: text);
    }
    final res = r('İçindekiler: şeker, kakao, tuz.', {'lactose'});
    expect(res.status, ResultStatus.safe);
    expect(res.unreadable, isFalse);
  });

  group('eklenen İngilizce adlar', () {
    const cases = [
      ('prawn', 'fish_shellfish', 'prawn (karides)'),
      ('cod', 'fish_shellfish', 'cod (morina)'),
      ('semolina', 'gluten', 'semolina (irmik)'),
      ('buttermilk', 'lactose', 'buttermilk (yayık ayranı)'),
      ('buttermilk', 'vegan', 'buttermilk (yayık ayranı)'),
      ('metabisulphite', 'sulfite', 'metabisulphite (metabisülfit)'),
      // Türkçe "metabisülfit" kelimesi bunu zaten yakalar; etiket yalın kalır.
      ('metabisulfite', 'sulfite', 'metabisulfite'),
      ('filbert', 'tree_nuts', 'filbert (fındık)'),
    ];
    for (final (word, id, label) in cases) {
      test('$word -> $id', () {
        final res = r('İçindekiler: sugar, salt, $word.', {id});
        expect(res.findings, [Finding(id, FindingKind.definite, label)]);
      });
    }
  });
}
