// Kayıt kurallarının testleri (saf Dart, ekran gerekmez).
import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/services/auth_rules.dart';

void main() {
  test('e-posta biçimi', () {
    for (final good in ['a@b.co', 'ad.soyad+1@ornek.com.tr']) {
      expect(looksLikeEmail(good), isTrue, reason: good);
    }
    for (final bad in ['', 'a', 'a@b', '@b.co', 'a b@c.co', 'a@@b.co']) {
      expect(looksLikeEmail(bad), isFalse, reason: bad);
    }
  });

  test('kullanıcı adının boşlukları temizlenir, harfleri değişmez', () {
    expect(cleanUsername('  İrem  Işık '), 'İrem Işık');
  });

  test('kullanıcı adı uzunluğu', () {
    expect(isValidUsername('ab'), isFalse);
    expect(isValidUsername('abc'), isTrue);
    expect(isValidUsername('a' * 30), isTrue);
    expect(isValidUsername('a' * 31), isFalse);
  });
}
