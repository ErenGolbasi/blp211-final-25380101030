// Kural motorunun "… içermez" bölümü: Türkçe beyan cümlelerini okur.

part of 'analyzer.dart';

extension _TurkishClaims on Analyzer {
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
}
