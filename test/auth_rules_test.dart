// Şifre özeti ve kayıt kurallarının testleri (saf Dart, ekran gerekmez).
import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/services/auth_rules.dart';

void main() {
  test('aynı tuz ve şifre aynı özeti verir', () {
    expect(hashPassword('Test1234', 'abc'), hashPassword('Test1234', 'abc'));
    expect(hashPassword('Test1234', 'abc').length, 64);
  });
  test('hashPassword sabit değer (tuz + şifre sırası)', () {
    // sha256('abcTest1234') değeri.
    expect(
      hashPassword('Test1234', 'abc'),
      '9f4213fce97a8ed4921f5f195b92ea42e81c47b3506c82f509fb552857887702',
    );
  });
  test('farklı tuz farklı özet verir', () {
    expect(hashPassword('Test1234', 'a'), isNot(hashPassword('Test1234', 'b')));
  });
  test('özet şifreyi içermez', () {
    expect(hashPassword('Test1234', 'abc').contains('Test1234'), isFalse);
  });
  test('tuz 32 hex karakter ve her seferinde farklı', () {
    final a = generateSalt(), b = generateSalt();
    expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(a, isNot(b));
  });
  test('normalizeUsername Türkçe harfler', () {
    expect(normalizeUsername('  Test1 '), 'test1');
    expect(normalizeUsername('İREM'), 'irem');
    expect(normalizeUsername('IŞIK'), 'ışık');
  });
  test('validateRegistration', () {
    expect(
      validateRegistration('ab', 'Test1234', 'Test1234'),
      RegistrationError.usernameTooShort,
    );
    expect(
      validateRegistration(' ab ', 'Test1234', 'Test1234'),
      RegistrationError.usernameTooShort,
    );
    expect(
      validateRegistration('test1', '12345', '12345'),
      RegistrationError.passwordTooShort,
    );
    expect(
      validateRegistration('test1', 'Test1234', 'Test1235'),
      RegistrationError.passwordsDoNotMatch,
    );
    expect(validateRegistration('test1', 'Test1234', 'Test1234'), isNull);
  });
}
