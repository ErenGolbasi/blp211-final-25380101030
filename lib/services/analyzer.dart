// Kural motoru: içindekiler metnini sözlükle karşılaştırıp yeşil/sarı/kırmızı üretir.
// Saf Dart; aynı metin + aynı seçim her zaman aynı sonucu verir.

import '../models/analysis.dart';
import '../models/dictionary.dart';
import '../models/result_status.dart';
import 'own_items.dart';

/// Türkçe küçük harfe çevirir (İ→i, I→ı, sonra toLowerCase).
String turkishLower(String s) {
  return s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
}

/// Türkçe harfleri ASCII karşılıklarına çevirir (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u).
String foldTurkish(String s) {
  const map = {
    'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g', 'ı': 'i', 'İ': 'i', 'I': 'i',
    'ö': 'o', 'Ö': 'o', 'ş': 's', 'Ş': 's', 'ü': 'u', 'Ü': 'u',
  };
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString();
}

/// Metinde listedeki kelimelerden biri TAM olarak geçiyor mu?
/// Metnin gerçek bir içindekiler listesi olduğunu doğrulamak için kullanılır.
bool hasAnyWord(String text, List<String> wordList) {
  String fold(String s) => foldTurkish(turkishLower(s));
  final wanted = wordList.map(fold).toSet();
  // Bütün dillerin harfleri kelimeye dahildir ("süß" içinden "su" çıkmaz).
  final separator = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  return fold(text).split(separator).any(wanted.contains);
}

// Harf/rakam dizileri (başlık ararken; OCR ilk harfi | ya da ! okuyabilir).
final RegExp _headingWord = RegExp(r'[a-z0-9|!]+');

/// Harfsiz küçük kelime "içindekiler" başlığı mı? Kavisli paketlerde OCR başlığı
/// bozabiliyor ("ondeiler"): "nde" + "i/k" taşıyan, "er" ile biten ve en çok
/// 4 harf farklı kelimeler de başlık sayılır.
bool isIngredientsHeading(String word) {
  // Doğru okunan başlık kelimenin başındadır ("maçindekiler" sayılmaz).
  if (word.contains('cindekil')) {
    return RegExp(r'^[il1|!]?cindekil').hasMatch(word);
  }
  return word.length >= 8 &&
      word.length <= 13 &&
      word.endsWith('er') &&
      RegExp('nde[ik]').hasMatch(word) &&
      !word.startsWith('uzerin') &&
      !word.startsWith('altin') &&
      !word.startsWith('paket') &&
      editDistance(word, 'icindekiler') <= 4;
}

/// İki kelime arasında en az kaç harf ekleme/silme/değiştirme var (Levenshtein).
int editDistance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final current = List<int>.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final change = previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final insert = current[j - 1] + 1;
      final delete = previous[j] + 1;
      current[j] = [change, insert, delete].reduce((x, y) => x < y ? x : y);
    }
    previous = current;
  }
  return previous[b.length];
}

/// Metinde "İçindekiler" başlığını arar; bulursa başlıktan sona kadar olan
/// ORİJİNAL metni döndürür, bulamazsa null. Başlık öncesi (marka, barkod) analiz edilmez.
String? ingredientsSection(String text) {
  final folded = foldTurkish(turkishLower(text));
  for (final match in _headingWord.allMatches(folded)) {
    if (!isIngredientsHeading(match[0]!)) continue;
    // Harf dönüşümleri uzunluğu değiştirmediği için konum orijinal metinde de geçerlidir.
    // Değiştirmişse (beklenmez) konumu güvenle taşıyamayız; metnin tamamını veriyoruz.
    if (folded.length != text.length) return text;
    return text.substring(match.start);
  }
  return null;
}

final RegExp _wordPattern = RegExp(r'[0-9a-zçğıöşü]+');
final RegExp _letterPattern = RegExp(r'[a-zçğıöşü]');
final RegExp _eCodeInText = RegExp(r'\be[\s\-]?(\d{3,4}[a-z]?)\b');
// Noktası cümle bölmeyen kısaltmalar ("emülg. (soya lesitini)", "kıv. art.").
const _abbreviations = [
  'bitk', 'vb', 'vs', 'min', 'max', 'maks', 'emülg', 'emül', 'stab', //
  'kıv', 'art', 'kor', 'ant', 'reg', 'düz', 'lez', 'vit',
];
// Cümle sonu: . ; ! ? — ama iki şey bölmez: iki rakam arasındaki nokta (10.5) ve
// kısaltma noktası. Kısaltma tam kelime olmalı (önünde harf/rakam yok): "şart." böler.
// (\b kullanılmadı: ş, ğ gibi Türkçe harfleri harf saymaz.)
final RegExp _sentenceBreak = RegExp(
    '(?<!(?<![0-9a-zçğıöşü])(?:${_abbreviations.join('|')}))'
    r'(?:(?<!\d)\.|\.(?!\d))|[;!?]');
// Kapanan parantezler.
const _closingBrackets = {')', ']', '}'};
// Bir satırı parçalarken: kelime, virgül (bölüm sonu), %, kapanan parantez ya da cümle sonu.
final RegExp _token = RegExp(
    '[0-9a-zçğıöşü]+|,|%|'
    r'[)\]}]|'
    '${_sentenceBreak.pattern}');
// "gluten ve laktoz içermez", "ne domuz ne de alkol" gibi sayımlarda bağlaçlar.
const _connectors = {'ve', 'veya', 'ile', 'ya', 'da', 'de', 'ne'};
// İngilizce sayımlarda bağlaçlar.
const _englishConnectors = {'and', 'or', 'nor'};
// "Süt içerir ama gluten içermez": bu kelimeden sonraki beyan yarım değildir.
const _contrastWords = {'ama', 'ancak', 'fakat'};
// "ürünüdür", "maddesidir" gibi yüklemler (harfsiz kelimede).
final RegExp _predicateEnding = RegExp(r'(dir|tir|dur|tur)$');
// Kısa kelimelerin alabildiği ekler (harfsiz): -lar, -lı, -sı, -nın, -dan, -la...
final RegExp _shortWordSuffix = RegExp(
    r'^(l[ae]r)?(l[iu]|s[iu]|[iu]|y[iu])?(n?[iu]n|n?[dt][ae]n?|y?l[ae]|k[iu])?$');
final RegExp _eCodeShape = RegExp(r'^e\d{3,4}[a-z]?$');

/// Metindeki tek bir kelime ve konumu.
class _Word {
  _Word(this.original, this.folded, this.sentence, this.segment, this.line);
  final String original; // küçük harfli, Türkçe harfli
  final String folded; // harfsiz kopya (eşleştirme bunun üzerinde)
  final int sentence; // kaçıncı cümle
  final int segment; // cümle içinde kaçıncı virgül bölümü
  final int line; // metinde kaçıncı satır
  bool closesBracket = false; // kelimeden sonra ")" geliyor
}

/// Bir cümlede "içerebilir" bölgesinin başlangıcı (satır + virgül bölümü).
class _TraceStart {
  const _TraceStart(this.line, this.segment);
  final int line;
  final int segment;
}

/// "içermez"den geriye yürürken en son geçilen şeyin türü.
enum _Step {
  negation, // "içermez" ifadesi
  link, // bağlaç, virgül ya da "kaynaklı / türevi"
  noun, // genel ad: "koruyucu", "bileşen"
  item, // sözlük maddesi: "süt", "domuz"
}

/// Sözlükten gelen aranacak bir ifade.
class _Phrase {
  const _Phrase(this.words, this.kind, this.isCode,
      {this.translation, this.strictShortWords = false});
  final List<String> words; // harfsiz kelimeler
  final FindingKind kind; // definite veya suspicious
  final bool isCode; // E kodu mu (tam kod eşleşmesi)
  final String? translation; // yalnız İngilizce adlarda: Türkçe karşılığı
  final bool strictShortWords; // bkz. SensitivityRule
  bool get isEnglish => translation != null;

  /// Bulguda görünen İngilizce ad: "milk (süt)".
  String get englishLabel {
    final name = words.join(' ');
    return name == translation ? name : '$name ($translation)';
  }
}

/// Bir ifadenin metindeki eşleşmesi.
class _Match {
  const _Match(this.start, this.length, this.phrase);
  final int start;
  final int length;
  final _Phrase phrase;
}

class Analyzer {
  Analyzer(this.dictionary)
      : _traceWords = dictionary.traceWords.map(_splitFolded).toList(),
        _negations = dictionary.negationWords.map(_splitFolded).toList(),
        _noClaimNegations = dictionary.noClaimNegations
            .map((w) => foldTurkish(turkishLower(w)))
            .toSet(),
        _linkWords =
            dictionary.linkWords.map((w) => foldTurkish(turkishLower(w))).toSet(),
        _claimNouns = dictionary.claimNouns.map(_splitFolded).toList(),
        _fillerWords = dictionary.fillerWords
            .map((w) => foldTurkish(turkishLower(w)))
            .toSet(),
        _negationSuffixes = dictionary.negationSuffixes
            .map((w) => foldTurkish(turkishLower(w)))
            .toList(),
        _englishNegations =
            dictionary.englishNegations.map(_splitFolded).toList() {
    // Olumsuzluk sayımında başka hassasiyetlerin ifadeleri de tanınsın diye hepsi toplanır.
    final all = [
      for (final rule in dictionary.sensitivities) ..._phrasesOf(rule),
    ];
    _allPhrases = all.where((p) => !p.isEnglish).toList();
    _englishItems = all.where((p) => p.isEnglish).toList();
  }

  final Dictionary dictionary;
  final List<List<String>> _traceWords;
  final List<List<String>> _negations;
  final Set<String> _noClaimNegations;
  final Set<String> _linkWords;
  final Set<String> _fillerWords;
  final List<List<String>> _claimNouns;
  final List<String> _negationSuffixes;
  final List<List<String>> _englishNegations;
  late final List<_Phrase> _allPhrases;
  late final List<_Phrase> _englishItems;

  /// [fuzzy]: metin OCR'dan geliyorsa bozuk okunan alerjen kelimeleri de aranır.
  AnalysisResult analyze(
    String text,
    Set<String> selectedIds, {
    bool fuzzy = false,
  }) {
    // Kullanıcının kendi maddeleri sözlüğe burada katılır; böylece hiçbir
    // çağıran onları unutup yanlışlıkla yeşil veremez.
    final known = {for (final rule in dictionary.sensitivities) rule.id};
    final ownRules = [
      for (final id in selectedIds)
        if (isOwnItem(id) && !known.contains(id)) ownItemRule(id),
    ];
    if (ownRules.isNotEmpty) {
      return Analyzer(dictionary.withRules(ownRules))
          .analyze(text, selectedIds, fuzzy: fuzzy);
    }

    final listSentences = <int>{}; // içindekiler listesi olan cümleler
    final words = _splitIntoWords(_prepare(text), listSentences);
    final unreadable = _isUnreadable(words);
    final traceStart = _traceRegionStarts(words);
    final negated = List<bool>.filled(words.length, false);
    final freeClaims = <String>[];
    _readNegations(words, listSentences, negated, freeClaims);
    _readEnglishNegations(words, negated, freeClaims);

    final findings = <Finding>[];
    for (final rule in dictionary.sensitivities) {
      if (!selectedIds.contains(rule.id)) continue;
      final found = _findForRule(rule, words, traceStart, negated);
      findings.addAll(found);
      if (fuzzy && found.every((f) => f.kind != FindingKind.definite)) {
        findings.addAll(_findUnclear(rule, words, negated));
      }
    }

    final hasDefinite = findings.any((f) => f.kind == FindingKind.definite);
    final ResultStatus status;
    if (hasDefinite) {
      status = ResultStatus.danger;
    } else if (findings.isNotEmpty || unreadable) {
      status = ResultStatus.caution;
    } else {
      status = ResultStatus.safe;
    }
    return AnalysisResult(
      status: status,
      findings: findings,
      unreadable: unreadable,
      noSensitivitiesSelected: selectedIds.isEmpty && !unreadable,
      freeClaims: freeClaims,
    );
  }

  // ---- 1. Hazırla ----

  /// Küçük harf, "E 471"/"E-471" → "e471". Satır sonları kalır (satır numarası için).
  String _prepare(String text) {
    var t = turkishLower(text).replaceAll(RegExp(r'[\r\t]'), ' ');
    // "doesn't" → "does not": kesme işareti kelimeyi ikiye bölmesin.
    t = t.replaceAll(RegExp(r"n['’‘`´]t\b"), ' not');
    t = t.replaceAllMapped(_eCodeInText, (m) => 'e${m[1]}');
    return t.replaceAll(RegExp(r' +'), ' ').trim();
  }

  // ---- 2. Böl ----

  /// Satır satır gezer; kelimeleri, virgülü (yeni bölüm) ve cümle sonunu (yeni cümle) ayırır.
  /// "İçindekiler" ya da % geçen cümlelerin numarasını [listSentences]'a yazar.
  List<_Word> _splitIntoWords(String text, Set<int> listSentences) {
    final words = <_Word>[];
    var sentence = 0;
    var segment = 0;
    final lines = text.split('\n');
    for (var line = 0; line < lines.length; line++) {
      for (final m in _token.allMatches(lines[line])) {
        final token = m[0]!;
        if (token == ',') {
          segment++;
        } else if (token == '%') {
          listSentences.add(sentence); // yüzde oranı ancak içerik listesinde olur
        } else if (_closingBrackets.contains(token)) {
          if (words.isNotEmpty) words.last.closesBracket = true;
        } else if (_wordPattern.hasMatch(token)) {
          final word = _Word(token, foldTurkish(token), sentence, segment, line);
          if (_isHeading(word)) listSentences.add(sentence);
          words.add(word);
        } else if (words.isEmpty || !_isHeading(words.last)) {
          // . ; ! ? — başlıktan hemen sonraysa bölmez (OCR ":" yerine ";" okuyabilir).
          // ";" listeyi bitirmez: liste cümlesinden sonraki de listedir.
          if (token == ';' && listSentences.contains(sentence)) {
            listSentences.add(sentence + 1);
          }
          sentence++;
          segment = 0;
        }
      }
    }
    return words;
  }

  /// "İçindekiler" başlığı mı? OCR ilk harfi yanlış okuyabildiği için ilk harfe bakmaz.
  bool _isHeading(_Word w) => isIngredientsHeading(w.folded);

  /// 3'ten az kelime ya da 10'dan az harf varsa okunamaz.
  bool _isUnreadable(List<_Word> words) {
    if (words.length < 3) return true;
    // "İçindekiler" başlığının harfleri içerik sayılmaz ("İçindekiler: n/a").
    final letters = words.where((w) => !_isHeading(w)).fold<int>(
        0, (sum, w) => sum + _letterPattern.allMatches(w.original).length);
    return letters < 10;
  }

  // ---- "içerebilir" bölgesi ----

  /// Her cümle için "iz" bölgesinin başlangıcı. Cümlede uyarı yoksa kayıt olmaz.
  /// Bölge: uyarı kelimesinin satırının başından cümle sonuna kadar.
  /// Cümlede "içindekiler" de varsa daha dar: uyarının virgül bölümünden başlar.
  Map<int, _TraceStart> _traceRegionStarts(List<_Word> words) {
    final firstTrace = <int, _Word>{};
    final hasMarker = <int>{};
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (_isHeading(w)) hasMarker.add(w.sentence);
      if (firstTrace.containsKey(w.sentence)) continue;
      if (_traceWords.any((tw) => _phraseMatchesAt(tw, words, i))) {
        firstTrace[w.sentence] = w;
      }
    }
    return {
      for (final e in firstTrace.entries)
        e.key: _TraceStart(e.value.line, hasMarker.contains(e.key) ? e.value.segment : 0),
    };
  }

  // ---- "içermez" cümle analizi ----

  /// Her olumsuzluk ifadesinden geriye yürür: kapsadığı kelimeleri [negated]
  /// listesinde işaretler, beyan edilen maddeleri [claims] listesine yazar.
  void _readNegations(List<_Word> words, Set<int> listSentences,
      List<bool> negated, List<String> claims) {
    var previousEnd = 0; // bir önceki "içermez"den sonraki ilk kelime
    for (var i = 0; i < words.length; i++) {
      final length = _negationLengthAt(words, i);
      if (length == 0) continue;
      final isList = listSentences.contains(words[i].sentence);
      var start = _claimStart(words, i, isList);
      // Yürüyüş yarıda kaldıysa virgülün ötesine güvenilmez:
      // yalnız "içermez"in kendi virgül bölümü kalır.
      if (!_reachedStart(words, start, i, previousEnd)) {
        while (words[start].segment != words[i].segment) {
          start++;
        }
      }
      final cutOff = _isCutOff(words, start, previousEnd);
      previousEnd = i + length;
      _mark(negated, start, i - start);
      // "içermeyen" olumsuzlar ama beyan sayılmaz ("gluten içermeyen tesiste").
      if (_noClaimNegations.contains(words[i].folded)) continue;
      _addClaims(words.sublist(start, i), claims, cutOff: cutOff);
    }
  }

  /// i. kelimede başlayan olumsuzluk ifadesinin kelime sayısı; yoksa 0.
  int _negationLengthAt(List<_Word> words, int i) {
    for (final negation in _negations) {
      if (_isExactlyAt(negation, words, i)) return negation.length;
    }
    return 0;
  }

  /// [start]'tan önce cümlede (ve önceki "içermez"den sonra) yalnız özne
  /// sözcükleri mi kaldı? Öyleyse yürüyüş başa ulaşmış sayılır.
  bool _reachedStart(List<_Word> words, int start, int negation, int previousEnd) {
    for (var i = start - 1; i >= previousEnd; i--) {
      if (words[i].sentence != words[negation].sentence) break;
      if (!_isSubjectWord(words[i])) return false;
    }
    return true;
  }

  /// Yürüyüş cümlenin ortasında, tanımadığı bir kelimede mi kaldı? ("Sentetik boya")
  /// Öyleyse en soldaki beyan parçası yarımdır.
  bool _isCutOff(List<_Word> words, int start, int previousEnd) {
    if (start <= previousEnd) return false; // metnin başı ya da önceki "içermez"
    final before = words[start - 1];
    final first = words[start];
    if (before.sentence != first.sentence) return false;
    if (before.segment != first.segment) return false; // arada virgül var
    if (before.line != first.line) return false; // üst satır
    if (_isSubjectWord(before) || _isHeading(before)) return false;
    return !_contrastWords.contains(before.folded);
  }

  /// Uyarı cümlesinin öznesi: "bu", "ürün", "ürünümüzde"...
  bool _isSubjectWord(_Word w) => w.folded == 'bu' || w.folded.startsWith('urun');

  /// [negation] sırasındaki olumsuzluğun kapsadığı ilk kelimenin sırası.
  /// Yalnızca tanıdığı kelimelerden geçer; tanımadığında durur (temkinli taraf).
  int _claimStart(List<_Word> words, int negation, bool isList) {
    var start = negation; // şimdiye kadar geçilen en soldaki kelime
    var last = _Step.negation;
    while (start > 0) {
      final j = start - 1;
      final word = words[j];
      if (word.sentence != words[negation].sentence) break;
      // ")" : parantezin içi önceki maddeye aittir, uyarıya değil.
      if (word.closesBracket) break;
      // "Süt ürünüdür": yüklem, önceki söz orada bitmiş.
      if (_predicateEnding.hasMatch(word.folded)) break;
      if (word.segment != words[start].segment) {
        // Arada virgül var: içindekiler listesinde geçilmez, ayrı uyarıda geçilir.
        if (isList) break;
        last = _Step.link;
      }
      // "hiçbir şekilde" kendinden sonrakini niteler: geçilir ama bağ sayılmaz
      // ("süt Hiçbir katkı maddesi içermez" sütü kapsamaz).
      if (_fillerWords.contains(word.folded)) {
        start = j;
        continue;
      }
      if (_connectors.contains(word.folded) || _linkWords.contains(word.folded)) {
        last = _Step.link;
        start = j;
        continue;
      }
      final noun = _nounLengthEndingAt(words, j);
      final item = _itemLengthEndingAt(words, j, isList);
      // Sözlükte de olan ad ("aroma"), arkasındaki genel ada bağsız katılmaz:
      // "..., aroma\nKoruyucu içermez" satırındaki aroma gerçek içeriktir.
      if (last == _Step.noun && item > 0) break;
      // Eşit uzunlukta genel ad sayılır; daha uzunsa sözlük maddesi ("boyar madde").
      if (noun > 0 && noun >= item && last != _Step.item) {
        last = _Step.noun;
        start -= noun;
      } else if (item > 0 && (last == _Step.negation || last == _Step.link)) {
        // Maddeden sonra bağsız bir ad geldiyse ("tereyağı koruyucu") buraya girmez.
        last = _Step.item;
        start -= item;
      } else {
        break;
      }
    }
    return start;
  }

  /// j. kelimede BİTEN en uzun genel adın kelime sayısı; yoksa 0.
  int _nounLengthEndingAt(List<_Word> words, int j) {
    var longest = 0;
    for (final noun in _claimNouns) {
      final i = j - noun.length + 1;
      if (noun.length > longest &&
          _inSameSegment(words, i, j) &&
          _phraseMatchesAt(noun, words, i)) {
        longest = noun.length;
      }
    }
    return longest;
  }

  /// j. kelimede BİTEN en uzun sözlük ifadesinin (tüm hassasiyetler) kelime sayısı; yoksa 0.
  int _itemLengthEndingAt(List<_Word> words, int j, bool isList) {
    var longest = 0;
    for (final phrase in _allPhrases) {
      final length = phrase.words.length;
      final i = j - length + 1;
      if (length <= longest || !_inSameSegment(words, i, j)) continue;
      // Listede ikili ad tek satırdadır: "süt\nYağ içermez" süt yağı değildir.
      if (isList && words[i].line != words[j].line) continue;
      if (_phraseFits(phrase, words, i)) longest = length;
    }
    return longest;
  }

  /// Kapsanan kelimeleri virgül ve bağlaçlardan parçalayıp beyan listesine ekler.
  /// cutOff: en soldaki parça yarımdır, yanlış alıntı olmasın diye yazılmaz.
  void _addClaims(List<_Word> covered, List<String> claims,
      {required bool cutOff}) {
    final pieces = <List<_Word>>[[]];
    for (var i = 0; i < covered.length; i++) {
      final word = covered[i];
      if (i > 0 && word.segment != covered[i - 1].segment) pieces.add([]);
      if (_connectors.contains(word.folded)) {
        pieces.add([]);
      } else {
        pieces.last.add(word);
      }
    }
    if (cutOff) pieces.removeAt(0);
    // Yalnız bağ kelimesinden oluşan parça ("türevleri") tek başına beyan olmaz:
    // öncekine "ve" ile eklenir, öncesi yoksa atılır.
    final found = <String>[];
    for (final piece in pieces) {
      // Beyan "bu ürün" gibi özne sözcükleriyle başlamaz.
      final claimWords = piece.skipWhile(_isSubjectWord).toList();
      if (claimWords.isEmpty) continue;
      final text = claimWords.map((w) => w.original).join(' ');
      if (!claimWords.every(_isLinkOrFiller)) {
        found.add(text);
      } else if (found.isNotEmpty) {
        found.last = '${found.last} ve $text';
      }
    }
    for (final claim in found) {
      if (!claims.contains(claim)) claims.add(claim);
    }
  }

  bool _isLinkOrFiller(_Word w) =>
      _linkWords.contains(w.folded) || _fillerWords.contains(w.folded);

  // ---- İngilizce beyanlar ----
  // Türkçenin tersine maddeler olumsuzluktan SONRA gelir ("does not contain pork")
  // ya da "free"den hemen önce ("pork free"). Yalnızca bilinen İngilizce kelimelerden
  // geçilir; böylece bir İngilizce cümle Türkçe içindekileri asla silmez.

  void _readEnglishNegations(
      List<_Word> words, List<bool> negated, List<String> claims) {
    for (var i = 0; i < words.length; i++) {
      final int from;
      final int to;
      final length = _englishNegationLengthAt(words, i);
      if (length > 0) {
        from = i + length;
        to = _englishClaimEnd(words, from);
      } else if (_isFreeSuffix(words, i)) {
        from = _englishClaimStart(words, i);
        to = i;
      } else {
        continue;
      }
      if (to <= from) continue;
      _mark(negated, from, to - from);
      _addEnglishClaims(words.sublist(from, to), claims);
    }
  }

  int _englishNegationLengthAt(List<_Word> words, int i) {
    var longest = 0;
    for (final negation in _englishNegations) {
      if (negation.length > longest && _isExactlyAt(negation, words, i)) {
        longest = negation.length;
      }
    }
    return longest;
  }

  /// "pork free": "free from / of" ileri bakar, "free range" beyan değildir.
  bool _isFreeSuffix(List<_Word> words, int i) {
    if (words[i].folded != 'free') return false;
    if (i + 1 >= words.length) return true;
    return !const {'from', 'of', 'range'}.contains(words[i + 1].folded);
  }

  /// [from]'dan ileri yürür; beyanın bittiği sırayı döndürür (o kelime dahil değil).
  int _englishClaimEnd(List<_Word> words, int from) {
    var j = from;
    var end = from; // son geçilen madde ya da adın hemen sonrası
    var afterName = false; // az önce bir madde/ad geçildi, arada bağlaç yok
    while (j < words.length) {
      final word = words[j];
      if (word.sentence != words[from - 1].sentence) break;
      if (j > from) {
        if (words[j - 1].closesBracket) break;
        if (word.segment != words[j - 1].segment) afterName = false;
      }
      if (_englishConnectors.contains(word.folded) ||
          dictionary.englishFillers.containsKey(word.folded)) {
        afterName = false;
        j++;
        continue;
      }
      final noun = _englishNoun(word) != null;
      final item = _englishItemAt(words, j);
      if (noun) {
        j++; // "pork derivatives": genel ad maddenin hemen ardından gelebilir
      } else if (item != null && !afterName) {
        j += item.words.length;
      } else {
        break;
      }
      end = j;
      afterName = true;
    }
    final reachedEnd = j >= words.length ||
        words[j].sentence != words[from - 1].sentence ||
        _englishNegationLengthAt(words, j) > 0;
    if (reachedEnd) return end;
    // Tanınmayan bir kelimede kaldıysa virgülün ötesine güvenilmez.
    for (var k = from; k < end; k++) {
      if (words[k].segment != words[from].segment) return k;
    }
    return end;
  }

  /// "free"den geriye yürür: "gluten and lactose free".
  int _englishClaimStart(List<_Word> words, int free) {
    var start = free;
    var needConnector = false;
    while (start > 0) {
      final word = words[start - 1];
      if (word.sentence != words[free].sentence ||
          word.segment != words[free].segment ||
          word.closesBracket) {
        break;
      }
      if (_englishConnectors.contains(word.folded)) {
        needConnector = false;
        start--;
        continue;
      }
      if (needConnector) break; // "milk gluten free": süt beyana girmez
      var length = _englishNoun(word) != null ? 1 : 0;
      for (final item in _englishItems) {
        final n = item.words.length;
        if (n > length && _englishAt(item.words, words, start - n)) length = n;
      }
      if (length == 0) break;
      start -= length;
      needConnector = true;
    }
    return start;
  }

  /// Sözlükteki İngilizce genel adın Türkçesi; değilse null.
  String? _englishNoun(_Word w) {
    for (final noun in dictionary.englishNouns.entries) {
      if (_sameEnglishWord(w.folded, noun.key)) return noun.value;
    }
    return null;
  }

  /// i. kelimede başlayan en uzun İngilizce madde; yoksa null.
  _Phrase? _englishItemAt(List<_Word> words, int i) {
    _Phrase? longest;
    for (final item in _englishItems) {
      if (item.words.length > (longest?.words.length ?? 0) &&
          _englishAt(item.words, words, i)) {
        longest = item;
      }
    }
    return longest;
  }

  /// İngilizce beyanı Türkçeye çevirip listeye ekler ("pork derivatives" → "domuz türevi").
  void _addEnglishClaims(List<_Word> covered, List<String> claims) {
    final piece = <String>[];
    var hasName = false;
    void finishPiece() {
      final claim = piece.join(' ');
      if (hasName && !claims.contains(claim)) claims.add(claim);
      piece.clear();
      hasName = false;
    }

    var i = 0;
    while (i < covered.length) {
      final word = covered[i];
      if (i > 0 && word.segment != covered[i - 1].segment) finishPiece();
      if (_englishConnectors.contains(word.folded)) {
        finishPiece();
        i++;
        continue;
      }
      final item = _englishItemAt(covered, i);
      if (item != null) {
        piece.add(item.translation!);
        hasName = true;
        i += item.words.length;
        continue;
      }
      final noun = _englishNoun(word);
      final translation = noun ?? dictionary.englishFillers[word.folded] ?? '';
      if (translation.isNotEmpty) {
        piece.add(translation);
        if (noun != null) hasName = true;
      }
      i++;
    }
    finishPiece();
  }

  /// İngilizce ad: kelimeler TAM eşleşir (çoğul -s, -es, -ies dahil). Kelime başı
  /// kullanılsaydı "soy", Türkçe "soyulmuş"u da yakalardı.
  bool _englishAt(List<String> phrase, List<_Word> words, int i) {
    if (i < 0 || i + phrase.length > words.length) return false;
    for (var j = 0; j < phrase.length; j++) {
      final w = words[i + j];
      if (w.sentence != words[i].sentence) return false;
      if (!_sameEnglishWord(w.folded, phrase[j])) return false;
    }
    return true;
  }

  static bool _sameEnglishWord(String word, String term) =>
      word == term ||
      word == '${term}s' ||
      word == '${term}es' ||
      (term.endsWith('y') &&
          word == '${term.substring(0, term.length - 1)}ies');

  // ---- 3-7. Eşleştir, ele, tür ver ----

  List<Finding> _findForRule(SensitivityRule rule, List<_Word> words,
      Map<int, _TraceStart> traceStart, List<bool> negated) {
    final used = List<bool>.filled(words.length, false);
    final exceptions = rule.exceptions.map(_splitLower).toList();
    final blocked = _blockedWords(words, exceptions);
    for (final exception in rule.englishExceptions.map(_splitFolded)) {
      for (var i = 0; i + exception.length <= words.length; i++) {
        if (_englishAt(exception, words, i)) _mark(blocked, i, exception.length);
      }
    }
    final matches = <_Match>[];

    final ownPhrases = _phrasesOf(rule);
    for (final phrase in ownPhrases) {
      final k = phrase.words.length;
      for (var i = 0; i + k <= words.length; i++) {
        if (!_phraseFits(phrase, words, i)) continue;
        if (_anyOf(used, i, k) || _anyOf(blocked, i, k)) continue;
        final suffixed = _hasNegationSuffix(phrase, words, i);
        // Ek yalnız takıldığı kelimeyi olumsuzlar ("süt, yağsız" hâlâ süttür):
        // ikili ifade sayılmaz, kelimeler kısa ifadelere bırakılır.
        if (suffixed && k > 1) continue;
        _mark(used, i, k);
        // Olumsuzsa bulgu yok ama kelimeler harcandı.
        if (suffixed || _allOf(negated, i, k)) continue;
        matches.add(_Match(i, k, phrase));
      }
    }

    matches.sort((x, y) => x.start.compareTo(y.start));
    final findings = <Finding>[];
    final freeKinds = _freeKinds(rule, words, matches, negated);
    for (final m in matches) {
      // "laktozsuz süt": bulgu değil.
      if (freeKinds.containsKey(m) && freeKinds[m] == null) continue;
      final written =
          words.sublist(m.start, m.start + m.length).map((w) => w.original);
      final finding = Finding(
        rule.id,
        freeKinds[m] ?? _kindOf(m, words, traceStart),
        m.phrase.isEnglish ? m.phrase.englishLabel : written.join(' '),
      );
      if (!findings.contains(finding)) findings.add(finding);
    }
    return findings;
  }

  // ---- "laktozsuz" ürünler ----

  /// i. kelimede başlayan "laktozsuz" / "lactose free" ibaresinin uzunluğu; yoksa 0.
  int _freeLengthAt(SensitivityRule rule, List<_Word> words, int i) {
    final word = words[i].folded;
    if (rule.freeWords.any((w) => word.startsWith(foldTurkish(w)))) return 1;
    final english = rule.coreWords.contains(word) &&
        i + 1 < words.length &&
        words[i + 1].folded == 'free' &&
        words[i + 1].sentence == words[i].sentence;
    return english ? 2 : 0;
  }

  /// Arındırma ibaresinin etkilediği eşleşmeler. null: bulgu değil ("laktozsuz
  /// süt"); suspicious: ürünün bütünü arındırılmış görünüyor, sarı kalır.
  Map<_Match, FindingKind?> _freeKinds(SensitivityRule rule, List<_Word> words,
      List<_Match> matches, List<bool> negated) {
    if (rule.freeWords.isEmpty) return const {};
    bool isCore(int i) =>
        rule.coreWords.any((w) => words[i].folded.startsWith(foldTurkish(w)));
    bool together(int i, int j) =>
        words[i].sentence == words[j].sentence &&
        words[i].segment == words[j].segment;

    final result = <_Match, FindingKind?>{};
    var wholeProduct = false;
    for (var i = 0; i < words.length; i++) {
      final word = words[i].folded;
      if (rule.freeSignals.any(word.startsWith)) wholeProduct = true;
      final length = _freeLengthAt(rule, words, i);
      if (length == 0) {
        if (negated[i] && isCore(i)) wholeProduct = true; // "laktoz içermez"
        continue;
      }
      final covered = _coveredByFree(words, matches, i, length, together);
      if (covered != null && !isCore(covered.start)) {
        result[covered] = null;
      } else {
        wholeProduct = true;
      }
    }
    if (wholeProduct) {
      for (final m in matches) {
        if (!isCore(m.start)) {
          result.putIfAbsent(m, () => FindingKind.suspicious);
        }
      }
    }
    return result;
  }

  /// İbarenin nitelediği tek madde: hemen ardından gelen ("laktozsuz yarım yağlı
  /// süt") ya da hemen önceki ("süt (laktozsuz)"). Virgülü ve bağlacı geçmez.
  _Match? _coveredByFree(List<_Word> words, List<_Match> matches, int start,
      int length, bool Function(int, int) together) {
    final last = start + length - 1;
    for (var i = last + 1; i < words.length; i++) {
      if (!together(last, i) || words[i - 1].closesBracket) break;
      if (_connectors.contains(words[i].folded)) break;
      for (final m in matches) {
        if (m.start == i) return m;
      }
    }
    for (final m in matches) {
      if (m.start + m.length == start && together(m.start, start)) return m;
    }
    return null;
  }

  /// Metin, kuralın maddesinden arındırıldığını söylüyor mu ("laktozsuz", laktaz)?
  bool saysFree(String text, String sensitivityId) {
    final rule =
        dictionary.sensitivities.firstWhere((r) => r.id == sensitivityId);
    final listSentences = <int>{};
    final words = _splitIntoWords(_prepare(text), listSentences);
    final negated = List<bool>.filled(words.length, false);
    _readNegations(words, listSentences, negated, []);
    for (var i = 0; i < words.length; i++) {
      if (_freeLengthAt(rule, words, i) > 0) return true;
      if (rule.freeSignals.any(words[i].folded.startsWith)) return true;
      if (negated[i] && rule.coreWords.any(words[i].folded.startsWith)) {
        return true;
      }
    }
    return false;
  }

  // ---- bozuk okunan kelimeler (yalnız OCR metni) ----

  /// Kesin anahtar kelimeye bir harf benzeyen ya da satır sonunda yarım kalan
  /// kelimeler. Emin olunmadığı için kırmızı değil "net okunamadı" (sarı) sayılır.
  List<Finding> _findUnclear(
    SensitivityRule rule,
    List<_Word> words,
    List<bool> negated,
  ) {
    final blocked = _blockedWords(
      words,
      rule.exceptions.map(_splitLower).toList(),
    );
    final lookalikes = dictionary.ocrLookalikes
        .map((w) => foldTurkish(turkishLower(w)))
        .toList();
    final findings = <Finding>[];
    for (var i = 0; i < words.length; i++) {
      final word = words[i].folded;
      if (negated[i] || blocked[i] || word.length < 4) continue;
      if (lookalikes.any(word.startsWith)) continue;
      // Doğru okunmuş bir sözlük kelimesi bozuk sayılmaz.
      if (_allPhrases.any((p) => p.words.length == 1 && _phraseFits(p, words, i))) {
        continue;
      }
      final lineEnd = i + 1 == words.length || words[i + 1].line != words[i].line;
      for (final keyword in rule.keywords) {
        final k = foldTurkish(turkishLower(keyword));
        if (k.length < 5 || k.contains(' ')) continue;
        // 5 harfliler kısa olduğu için daha sıkı: aynı uzunluk, tek harf yanlış.
        final similar = k.length == 5
            ? word.length == 5 && editDistance(word, k) == 1
            : (lineEnd && k.startsWith(word) && k.length - word.length <= 2) ||
                _oneLetterOff(word, k);
        if (similar) {
          final finding = Finding(
            rule.id,
            FindingKind.unclear,
            '${words[i].original} ($keyword?)',
          );
          if (!findings.contains(finding)) findings.add(finding);
          break;
        }
      }
    }
    return findings;
  }

  /// Kelimenin başı (ek olabilir) anahtar kelimeden tam bir harf farklı mı?
  bool _oneLetterOff(String word, String keyword) {
    for (var length = keyword.length - 1; length <= keyword.length + 1; length++) {
      if (length > word.length) break;
      if (editDistance(word.substring(0, length), keyword) == 1) return true;
    }
    return false;
  }

  /// Kuralın ifadeleri: uzun olan önce; eşit uzunlukta kesinler şüphelilerden önce.
  List<_Phrase> _phrasesOf(SensitivityRule rule) {
    final phrases = <_Phrase>[
      for (final k in rule.keywords)
        _Phrase(_splitFolded(k), FindingKind.definite, false,
            strictShortWords: rule.strictShortWords),
      for (final c in rule.eCodes)
        _Phrase(_splitFolded(c), FindingKind.definite, true),
      for (final s in rule.suspicious)
        _Phrase(_splitFolded(s), FindingKind.suspicious, _eCodeShape.hasMatch(s)),
      for (final e in rule.english.entries)
        _Phrase(_splitFolded(e.key), FindingKind.definite, false,
            translation: e.value),
      for (final e in rule.englishSuspicious.entries)
        _Phrase(_splitFolded(e.key), FindingKind.suspicious, false,
            translation: e.value),
    ].where((p) => p.words.isNotEmpty).toList();
    // List.sort kararlı olmayabilir; sırayı açıkça belirtiyoruz.
    final indexed = phrases.asMap().entries.toList()
      ..sort((x, y) {
        final byLength = y.value.words.length.compareTo(x.value.words.length);
        if (byLength != 0) return byLength;
        final byKind = x.value.kind.index.compareTo(y.value.kind.index);
        if (byKind != 0) return byKind;
        return x.key.compareTo(y.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  /// İstisnaya uyan kelimelerin işaretlenmiş listesi.
  List<bool> _blockedWords(List<_Word> words, List<List<String>> exceptions) {
    final blocked = List<bool>.filled(words.length, false);
    for (final ex in exceptions) {
      if (ex.isEmpty) continue;
      for (var i = 0; i + ex.length <= words.length; i++) {
        if (_phraseMatchesAt(ex, words, i, unfolded: true)) _mark(blocked, i, ex.length);
      }
    }
    return blocked;
  }

  /// İfade, i. kelimeden başlayarak aynı cümlede art arda uyuyor mu?
  bool _phraseFits(_Phrase phrase, List<_Word> words, int i) {
    if (phrase.isCode) return RegExp('^${phrase.words.first}[a-z]*\$').hasMatch(words[i].folded);
    if (phrase.isEnglish) return _englishAt(phrase.words, words, i);
    if (!_phraseMatchesAt(phrase.words, words, i)) return false;
    if (!phrase.strictShortWords) return true;
    for (var j = 0; j < phrase.words.length; j++) {
      final stem = phrase.words[j];
      final rest = words[i + j].folded.substring(stem.length);
      if (stem.length <= 4 && !_shortWordSuffix.hasMatch(rest)) return false;
    }
    return true;
  }

  /// Her ifade kelimesi, ilgili metin kelimesinin başındaysa (aynı cümlede) doğru.
  /// unfolded: true ise harfsiz kopya yerine Türkçe harfli kelimeyle karşılaştırır (istisnalar).
  bool _phraseMatchesAt(List<String> phrase, List<_Word> words, int i,
      {bool unfolded = false}) {
    if (phrase.isEmpty || i + phrase.length > words.length) return false;
    for (var j = 0; j < phrase.length; j++) {
      final w = words[i + j];
      if (w.sentence != words[i].sentence) return false;
      if (!(unfolded ? w.original : w.folded).startsWith(phrase[j])) return false;
    }
    return true;
  }

  /// İfadenin herhangi bir kelimesinde "glutensiz" gibi olumsuzluk eki var mı?
  /// ("sütsüz ürün" de "süt ürün" sayılmasın. "içermez" analizi _readNegations'ta.)
  bool _hasNegationSuffix(_Phrase phrase, List<_Word> words, int start) {
    if (phrase.isCode || phrase.isEnglish) return false;
    for (var j = 0; j < phrase.words.length; j++) {
      final stem = phrase.words[j];
      final word = words[start + j].folded;
      if (_negationSuffixes.any((suffix) => word.startsWith('$stem$suffix'))) {
        return true;
      }
    }
    return false;
  }

  FindingKind _kindOf(_Match m, List<_Word> words, Map<int, _TraceStart> traceStart) {
    if (m.phrase.kind == FindingKind.suspicious) return FindingKind.suspicious;
    final first = words[m.start];
    final from = traceStart[first.sentence];
    if (from != null && first.line >= from.line && first.segment >= from.segment) {
      return FindingKind.trace;
    }
    return FindingKind.definite;
  }

  // ---- küçük yardımcılar ----

  static List<String> _splitFolded(String phrase) {
    return _wordPattern
        .allMatches(foldTurkish(turkishLower(phrase)))
        .map((m) => m[0]!)
        .toList();
  }

  /// Türkçe küçük harfli ama harfsizleştirilmemiş kelimeler (istisnalar için).
  static List<String> _splitLower(String phrase) {
    return _wordPattern.allMatches(turkishLower(phrase)).map((m) => m[0]!).toList();
  }

  /// İfade, i. kelimeden başlayarak aynı cümlede TAM kelimelerle geçiyor mu?
  bool _isExactlyAt(List<String> phrase, List<_Word> words, int i) {
    if (phrase.isEmpty || i + phrase.length > words.length) return false;
    for (var j = 0; j < phrase.length; j++) {
      final w = words[i + j];
      if (w.sentence != words[i].sentence || w.folded != phrase[j]) return false;
    }
    return true;
  }

  /// i..j arası metnin içinde, aynı virgül bölümünde ve arada ")" yok mu?
  bool _inSameSegment(List<_Word> words, int i, int j) =>
      i >= 0 &&
      words[i].segment == words[j].segment &&
      !words.sublist(i, j).any((w) => w.closesBracket);

  bool _allOf(List<bool> flags, int start, int length) {
    for (var i = start; i < start + length; i++) {
      if (!flags[i]) return false;
    }
    return true;
  }

  bool _anyOf(List<bool> flags, int start, int length) {
    for (var i = start; i < start + length; i++) {
      if (flags[i]) return true;
    }
    return false;
  }

  void _mark(List<bool> flags, int start, int length) {
    for (var i = start; i < start + length; i++) {
      flags[i] = true;
    }
  }
}
