// "Kendi yasaklı maddelerim": kullanıcının yazdığı maddeler (SPEC 1.15).
// Hassasiyet seçimlerinin içinde "own:tarçın" biçiminde bir kimlikle durur;
// böylece saklama, tarama ve eski sonuç uyarısı onlar için de aynen çalışır.

import '../app_strings.dart';
import '../models/dictionary.dart';
import 'turkish_text.dart';

const String _prefix = 'own:';
const int minOwnItemLength = 3;
const int maxOwnItemLength = 40;
const int maxOwnItems = 30;

final RegExp _notWord = RegExp(r'[^0-9a-zçğıöşü]+');
final RegExp _eCode = RegExp(r'^e ?(\d{3,4}[a-z]?)$');

bool isOwnItem(String id) => id.startsWith(_prefix);

/// Virgülle ayrılmış yazıyı kimliklere çevirir; geçersiz parçalar atlanır.
List<String> parseOwnItems(String text) {
  final ids = <String>{};
  for (final part in text.split(',')) {
    var item = turkishLower(part).replaceAll(_notWord, ' ').trim();
    item = item.replaceFirstMapped(_eCode, (m) => 'e${m[1]}'); // "E 330"
    if (item.length < minOwnItemLength || item.length > maxOwnItemLength) {
      continue;
    }
    if (!RegExp('[a-zçğıöşü]').hasMatch(item)) continue; // yalnız rakam
    ids.add('$_prefix$item');
  }
  return ids.toList();
}

/// Ekranda görünen ad: "own:tarçın" → "Tarçın".
String ownItemName(String id) {
  final item = id.substring(_prefix.length);
  final first = switch (item[0]) {
    'i' => 'İ',
    'ı' => 'I',
    final other => other.toUpperCase(),
  };
  return '$first${item.substring(1)}';
}

/// Maddenin kural motorundaki karşılığı.
SensitivityRule ownItemRule(String id) {
  final item = id.substring(_prefix.length);
  final isCode = _eCode.hasMatch(item);
  return SensitivityRule(
    id: id,
    description: AppStrings.ownItemReason,
    keywords: isCode ? const [] : [item, ?_softened(item)],
    eCodes: isCode ? [item] : const [],
    suspicious: const [],
    exceptions: const [],
    strictShortWords: true,
  );
}

/// Ek alınca yumuşayan son harf: "şurup" → "şurub" (şurubu), "fıstık" → "fıstığ".
String? _softened(String item) {
  const soft = {'p': 'b', 'ç': 'c', 't': 'd', 'k': 'ğ'};
  final last = soft[item[item.length - 1]];
  return last == null ? null : item.substring(0, item.length - 1) + last;
}
