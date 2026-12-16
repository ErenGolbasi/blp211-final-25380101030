// Kullanıcı adı ve şifre kuralları: tuz üretme, şifre özeti, doğrulama.
// Ekrandan ve veritabanından bağımsız, saf Dart kodu.
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

const int minUsernameLength = 3;
const int minPasswordLength = 6;

enum RegistrationError {
  usernameTooShort,
  passwordTooShort,
  passwordsDoNotMatch,
}

/// 16 rastgele bayttan 32 karakterlik hex tuz üretir.
String generateSalt() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  // Her bayt 2 hex karaktere çevrilir (örn. 10 -> "0a").
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Şifreyi tuzla birleştirip SHA-256 özetini (64 hex karakter) döndürür.
String hashPassword(String password, String salt) {
  return sha256.convert(utf8.encode(salt + password)).toString();
}

/// Baştaki/sondaki boşlukları atar, Türkçe kurallarıyla küçük harfe çevirir.
String normalizeUsername(String raw) {
  // Dart'ın toLowerCase'i İ ve I'yı Türkçe yapmaz; önce elle çeviriyoruz.
  final turkish = raw.replaceAll('İ', 'i').replaceAll('I', 'ı');
  return turkish.toLowerCase().trim();
}

/// İlk bulunan hatayı döndürür; sorun yoksa null.
RegistrationError? validateRegistration(
  String username,
  String password,
  String confirm,
) {
  if (normalizeUsername(username).length < minUsernameLength) {
    return RegistrationError.usernameTooShort;
  }
  if (password.length < minPasswordLength) {
    return RegistrationError.passwordTooShort;
  }
  if (password != confirm) {
    return RegistrationError.passwordsDoNotMatch;
  }
  return null;
}
