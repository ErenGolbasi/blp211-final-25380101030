// Open Food Facts'ten barkodla ürün getirir.
// Testlerde `OffClient.instance` sahte HTTP istemcili bir nesneyle değiştirilir.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/off_product.dart';

/// İnternet yok ya da sunucuya ulaşılamıyor ("ürün bulunamadı"dan farklı).
class OffOfflineException implements Exception {}

class OffClient {
  OffClient({http.Client? client}) : _client = client ?? http.Client();

  // Final değil: testlerde sahte istemciyle değiştirilebilir.
  static OffClient instance = OffClient();

  final http.Client _client;

  // İletişim adresi koda yazılmaz; derlerken --dart-define=OFF_CONTACT=... ile
  // verilebilir.
  static String get userAgent {
    const contact = String.fromEnvironment('OFF_CONTACT');
    return contact.isEmpty ? 'Okibi/1.0' : 'Okibi/1.0 ($contact)';
  }

  /// Ürünü döndürür. Bulunamazsa ya da yanıt bozuksa null.
  /// Bağlantı kurulamazsa [OffOfflineException] fırlatır.
  Future<OffProduct?> fetch(String barcode) async {
    // Barkod 8-14 rakam değilse istek yapılmaz.
    if (!RegExp(r'^\d{8,14}$').hasMatch(barcode)) return null;

    final url = Uri.parse(
      'https://world.openfoodfacts.org/api/v2/product/$barcode.json'
      '?fields=product_name,product_name_tr,product_name_en,lang,'
      'ingredients_text,ingredients_text_tr,'
      'ingredients_text_en,allergens_tags,traces_tags',
    );

    try {
      final response = await _client.get(url, headers: {
        'User-Agent': userAgent,
      }).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      // Türkçe harfler bozulmasın diye baytlar UTF-8 olarak çözülür.
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      // status 1: ürün bulundu.
      if (body['status'] != 1) return null;
      return OffProduct.fromJson(body['product']);
    } catch (e) {
      if (kDebugMode) debugPrint('Open Food Facts hatası: ${e.runtimeType}');
      // Bağlantı yok ya da zaman aşımı: ekran "internet yok" diyebilsin.
      if (e is http.ClientException ||
          e is SocketException ||
          e is TimeoutException) {
        throw OffOfflineException();
      }
      // Bozuk yanıt: uygulama kapanmaz, ürün bulunamadı sayılır.
      return null;
    }
  }
}
