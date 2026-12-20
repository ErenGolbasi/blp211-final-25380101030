// Kural motoru: içindekiler metnini sözlükle karşılaştırıp yeşil/sarı/kırmızı üretir.
// Saf Dart; aynı metin + aynı seçim her zaman aynı sonucu verir.

import '../models/analysis.dart';
import '../models/dictionary.dart';
import '../models/result_status.dart';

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

final RegExp _wordPattern = RegExp(r'[0-9a-zçğıöşü]+');
final RegExp _letterPattern = RegExp(r'[a-zçğıöşü]');
final RegExp _eCodeInText = RegExp(r'\be[\s\-]?(\d{3,4}[a-z]?)\b');
// Cümle sonu: . ; ! ? — ama iki rakam arasındaki nokta (10.5) ondalıktır, bölmez.
final RegExp _sentenceBreak = RegExp(r'(?<!\d)\.|\.(?!\d)|[;!?]');
final RegExp _eCodeShape = RegExp(r'^e\d{3,4}[a-z]?$');

/// Metindeki tek bir kelime ve konumu.
class _Word {
  const _Word(this.original, this.folded, this.sentence, this.segment);
  final String original; // küçük harfli, Türkçe harfli
  final String folded; // harfsiz kopya (eşleştirme bunun üzerinde)
  final int sentence; // kaçıncı cümle
  final int segment; // cümle içinde kaçıncı virgül bölümü
}

/// Sözlükten gelen aranacak bir ifade.
class _Phrase {
  const _Phrase(this.words, this.kind, this.isCode);
  final List<String> words; // harfsiz kelimeler
  final FindingKind kind; // definite veya suspicious
  final bool isCode; // E kodu mu (tam kod eşleşmesi)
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
        _negationWords =
            dictionary.negationWords.map((w) => foldTurkish(turkishLower(w))).toSet(),
        _negationSuffixes = dictionary.negationSuffixes
            .map((w) => foldTurkish(turkishLower(w)))
            .toList(),
        _marker = foldTurkish(turkishLower(dictionary.ingredientsMarker));

  final Dictionary dictionary;
  final List<List<String>> _traceWords;
  final Set<String> _negationWords;
  final List<String> _negationSuffixes;
  final String _marker;

  AnalysisResult analyze(String text, Set<String> selectedIds) {
    final words = _splitIntoWords(_prepare(text));
    final unreadable = _isUnreadable(words);
    final traceStart = _traceRegionStarts(words);

    final findings = <Finding>[];
    for (final rule in dictionary.sensitivities) {
      if (!selectedIds.contains(rule.id)) continue;
      findings.addAll(_findForRule(rule, words, traceStart));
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
    );
  }

  // ---- 1. Hazırla ----

  /// Küçük harf, satır sonu → boşluk, "E 471"/"E-471" → "e471".
  String _prepare(String text) {
    var t = turkishLower(text).replaceAll(RegExp(r'[\r\n\t]'), ' ');
    t = t.replaceAllMapped(_eCodeInText, (m) => 'e${m[1]}');
    return t.replaceAll(RegExp(r' +'), ' ').trim();
  }

  // ---- 2. Böl ----

  /// Cümle (. ; ! ?) → bölüm (,) → kelime sırasıyla ayırır.
  List<_Word> _splitIntoWords(String text) {
    final words = <_Word>[];
    final sentences = text.split(_sentenceBreak);
    for (var s = 0; s < sentences.length; s++) {
      final segments = sentences[s].split(',');
      for (var g = 0; g < segments.length; g++) {
        for (final m in _wordPattern.allMatches(segments[g])) {
          final original = m[0]!;
          words.add(_Word(original, foldTurkish(original), s, g));
        }
      }
    }
    return words;
  }

  /// 3'ten az kelime ya da 10'dan az harf varsa okunamaz.
  bool _isUnreadable(List<_Word> words) {
    if (words.length < 3) return true;
    final letters = words.fold<int>(
        0, (sum, w) => sum + _letterPattern.allMatches(w.original).length);
    return letters < 10;
  }

  // ---- "içerebilir" bölgesi ----

  /// Her cümle için, o cümlede hangi bölümden itibaren "iz" bölgesi başlar.
  /// Cümlede iz uyarısı yoksa kayıt olmaz.
  Map<int, int> _traceRegionStarts(List<_Word> words) {
    final result = <int, int>{};
    final hasMarker = <int>{};
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (w.folded.startsWith(_marker)) hasMarker.add(w.sentence);
      if (result.containsKey(w.sentence)) continue;
      for (final tw in _traceWords) {
        if (_phraseMatchesAt(tw, words, i)) {
          result[w.sentence] = w.segment;
          break;
        }
      }
    }
    // İçindekiler de geçiyorsa bölge ilk uyarının bölümünden başlar; yoksa cümlenin tamamı.
    return {
      for (final e in result.entries)
        e.key: hasMarker.contains(e.key) ? e.value : 0,
    };
  }

  // ---- 3-7. Eşleştir, ele, tür ver ----

  List<Finding> _findForRule(
      SensitivityRule rule, List<_Word> words, Map<int, int> traceStart) {
    final used = List<bool>.filled(words.length, false);
    final exceptions = rule.exceptions.map(_splitFolded).toList();
    final blocked = _blockedWords(words, exceptions);
    final matches = <_Match>[];

    for (final phrase in _phrasesOf(rule)) {
      final k = phrase.words.length;
      for (var i = 0; i + k <= words.length; i++) {
        if (!_phraseFits(phrase, words, i)) continue;
        if (_anyOf(used, i, k) || _anyOf(blocked, i, k)) continue;
        _mark(used, i, k);
        if (_isNegated(phrase, words, i)) continue; // olumsuz: bulgu yok ama kelimeler harcandı
        matches.add(_Match(i, k, phrase));
      }
    }

    matches.sort((x, y) => x.start.compareTo(y.start));
    final findings = <Finding>[];
    for (final m in matches) {
      final finding = Finding(rule.id, _kindOf(m, words, traceStart),
          words.sublist(m.start, m.start + m.length).map((w) => w.original).join(' '));
      if (!findings.contains(finding)) findings.add(finding);
    }
    return findings;
  }

  /// Kuralın ifadeleri: uzun olan önce; eşit uzunlukta kesinler şüphelilerden önce.
  List<_Phrase> _phrasesOf(SensitivityRule rule) {
    final phrases = <_Phrase>[
      for (final k in rule.keywords)
        _Phrase(_splitFolded(k), FindingKind.definite, false),
      for (final c in rule.eCodes)
        _Phrase(_splitFolded(c), FindingKind.definite, true),
      for (final s in rule.suspicious)
        _Phrase(_splitFolded(s), FindingKind.suspicious, _eCodeShape.hasMatch(s)),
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
        if (_phraseMatchesAt(ex, words, i)) _mark(blocked, i, ex.length);
      }
    }
    return blocked;
  }

  /// İfade, i. kelimeden başlayarak aynı cümlede art arda uyuyor mu?
  bool _phraseFits(_Phrase phrase, List<_Word> words, int i) {
    if (phrase.isCode) return RegExp('^${phrase.words.first}[a-z]*\$').hasMatch(words[i].folded);
    return _phraseMatchesAt(phrase.words, words, i);
  }

  /// Her ifade kelimesi, ilgili metin kelimesinin başındaysa (aynı cümlede) doğru.
  bool _phraseMatchesAt(List<String> phrase, List<_Word> words, int i) {
    if (phrase.isEmpty || i + phrase.length > words.length) return false;
    for (var j = 0; j < phrase.length; j++) {
      final w = words[i + j];
      if (w.sentence != words[i].sentence) return false;
      if (!w.folded.startsWith(phrase[j])) return false;
    }
    return true;
  }

  /// "glutensiz" gibi ek ya da "içermez" gibi sonraki kelime olumsuzluk mu?
  bool _isNegated(_Phrase phrase, List<_Word> words, int start) {
    final last = start + phrase.words.length - 1;
    final lastWord = words[last].folded;
    if (!phrase.isCode) {
      final stem = phrase.words.last;
      for (final suffix in _negationSuffixes) {
        if (lastWord.startsWith('$stem$suffix')) return true;
      }
    }
    for (var j = last + 1; j <= last + 3 && j < words.length; j++) {
      if (words[j].sentence != words[last].sentence ||
          words[j].segment != words[last].segment) {
        break;
      }
      if (_negationWords.contains(words[j].folded)) return true;
    }
    return false;
  }

  FindingKind _kindOf(_Match m, List<_Word> words, Map<int, int> traceStart) {
    if (m.phrase.kind == FindingKind.suspicious) return FindingKind.suspicious;
    final first = words[m.start];
    final from = traceStart[first.sentence];
    if (from != null && first.segment >= from) return FindingKind.trace;
    return FindingKind.definite;
  }

  // ---- küçük yardımcılar ----

  static List<String> _splitFolded(String phrase) {
    return _wordPattern
        .allMatches(foldTurkish(turkishLower(phrase)))
        .map((m) => m[0]!)
        .toList();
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
