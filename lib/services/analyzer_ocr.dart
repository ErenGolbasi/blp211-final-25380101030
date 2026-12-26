// Kural motorunun OCR bölümü: bir harfi yanlış okunmuş alerjen kelimeleri bulur.

part of 'analyzer.dart';

extension _UnclearWords on Analyzer {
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
      rule.exceptions.map(Analyzer._splitLower).toList(),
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
        _Phrase(Analyzer._splitFolded(k), FindingKind.definite, false,
            strictShortWords: rule.strictShortWords),
      for (final c in rule.eCodes)
        _Phrase(Analyzer._splitFolded(c), FindingKind.definite, true),
      for (final s in rule.suspicious)
        _Phrase(Analyzer._splitFolded(s), FindingKind.suspicious, _eCodeShape.hasMatch(s)),
      for (final e in rule.english.entries)
        _Phrase(Analyzer._splitFolded(e.key), FindingKind.definite, false,
            translation: e.value),
      for (final e in rule.englishSuspicious.entries)
        _Phrase(Analyzer._splitFolded(e.key), FindingKind.suspicious, false,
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
}
