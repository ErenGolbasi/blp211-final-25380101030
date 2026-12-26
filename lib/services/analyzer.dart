// Kural motoru: içindekiler metnini sözlükle karşılaştırıp yeşil/sarı/kırmızı üretir.
// Saf Dart; aynı metin + aynı seçim her zaman aynı sonucu verir.

import '../models/analysis.dart';
import '../models/dictionary.dart';
import '../models/result_status.dart';
import 'own_items.dart';
import 'turkish_text.dart';

part 'analyzer_claims.dart';
part 'analyzer_english_claims.dart';
part 'analyzer_ocr.dart';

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
