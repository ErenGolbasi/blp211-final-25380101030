// Kural motorunun İngilizce beyan bölümü: "does not contain", "… free".

part of 'analyzer.dart';

extension _EnglishClaims on Analyzer {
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
}
