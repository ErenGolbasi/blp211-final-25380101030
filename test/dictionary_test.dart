import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/models/dictionary.dart';

void main() {
  final dict =
      Dictionary.parse(File('assets/dictionary/tr.json').readAsStringSync());

  test('sözlük kimlikleri AppStrings ile aynı sırada', () {
    expect(dict.sensitivities.map((s) => s.id).toList(),
        AppStrings.sensitivities.map((s) => s.id).toList());
  });

  test('her hassasiyetin kelimesi veya E kodu var', () {
    for (final s in dict.sensitivities) {
      expect(s.keywords.isNotEmpty || s.eCodes.isNotEmpty, isTrue, reason: s.id);
      expect(s.description.trim(), isNotEmpty, reason: s.id);
    }
  });

  test('E kodları e+rakam biçiminde', () {
    final re = RegExp(r'^e\d{3,4}[a-z]?$');
    for (final s in dict.sensitivities) {
      for (final c in s.eCodes) {
        expect(re.hasMatch(c), isTrue, reason: '${s.id}: $c');
      }
    }
  });

  test('kelimeler küçük harf ve boşluksuz uçlu', () {
    for (final s in dict.sensitivities) {
      for (final w in [...s.keywords, ...s.suspicious, ...s.exceptions]) {
        expect(w, w.trim(), reason: '${s.id}: "$w"');
        expect(RegExp('[İI]').hasMatch(w), isFalse, reason: '${s.id}: $w');
      }
    }
  });
}
