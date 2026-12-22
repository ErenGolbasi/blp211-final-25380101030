// Kameradan barkod numarası okur.
// Testlerde `BarcodeReader.instance` sahte bir okuyucuyla değiştirilir.

import 'package:flutter/material.dart';

import '../screens/barcode_screen.dart';

abstract class BarcodeReader {
  static BarcodeReader instance = ScreenBarcodeReader();

  // Barkod numarasını döndürür; kullanıcı vazgeçerse null döner.
  Future<String?> scan(BuildContext context);
}

class ScreenBarcodeReader implements BarcodeReader {
  // Barkod ekranını açar; geri basılırsa null gelir.
  @override
  Future<String?> scan(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScreen()),
    );
  }
}

// Okunan değerlerden 8-14 rakamlı ilkini döndürür; yoksa null.
String? firstProductBarcode(Iterable<String?> values) {
  final digits = RegExp(r'^\d{8,14}$');
  for (final value in values) {
    if (value != null && digits.hasMatch(value)) return value;
  }
  return null;
}
