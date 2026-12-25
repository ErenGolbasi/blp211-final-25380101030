// Markette coinle alınabilen şeyler. Saf Dart.

/// Ne satılıyor? Fiyat türe bağlıdır; firestore.rules da aynı fiyatı arar.
enum ShopKind {
  theme(200),
  font(100),
  voice(300);

  const ShopKind(this.price);

  final int price;
}

class ShopItem {
  const ShopItem(this.kind, this.name);

  final ShopKind kind;

  /// Değişmeyen kısa ad, ör. `okyanus`; ekranda bunun Türkçesi yazar.
  final String name;

  /// Hesapta saklanan kimlik, ör. `theme:okyanus`.
  String get id => '${kind.name}:$name';

  int get price => kind.price;
}
