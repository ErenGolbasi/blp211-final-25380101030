// Kayıt kuralları: e-posta biçimi, kullanıcı adı, şifre uzunluğu.
// Ekrandan ve Firebase'den bağımsız, saf Dart kodu.

const int minUsernameLength = 3;
const int maxUsernameLength = 30;
const int minPasswordLength = 6;

/// Yazım hatasını yakalar: bir "@", ardından noktalı bir adres, boşluk yok.
/// Adresin gerçekten var olduğunu doğrulama e-postası gösterir.
bool looksLikeEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

/// Baştaki ve sondaki boşlukları atar, aradakileri teke indirir.
String cleanUsername(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), ' ');

bool isValidUsername(String username) =>
    username.length >= minUsernameLength &&
    username.length <= maxUsernameLength;
