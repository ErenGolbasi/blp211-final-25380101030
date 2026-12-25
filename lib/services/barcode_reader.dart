// Kameradan barkod numarası okur.
// Testlerde `BarcodeReader.instance` sahte bir okuyucuyla değiştirilir.

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../screens/barcode_screen.dart';
import '../widgets/night_only.dart';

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
      MaterialPageRoute(
        builder: (_) => const NightOnly(child: BarcodeScreen()),
      ),
    );
  }
}

// Market ürünlerindeki barkod türleri.
const Set<BarcodeFormat> _retailFormats = {
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
};

// QR ya da başka türdeki kodların içindeki rakamlar ürün barkodu sayılmaz.
String? firstRetailBarcode(Iterable<Barcode> barcodes) {
  return firstProductBarcode(
    barcodes
        .where((b) => _retailFormats.contains(b.format))
        .map((b) => b.rawValue),
  );
}

// Okunan değerlerden 8-14 rakamlı ilkini döndürür; yoksa null.
String? firstProductBarcode(Iterable<String?> values) {
  final digits = RegExp(r'^\d{8,14}$');
  for (final value in values) {
    if (value != null && digits.hasMatch(value)) return value;
  }
  return null;
}
