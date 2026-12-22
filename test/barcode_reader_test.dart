// Kameranın okuduğu kodlardan yalnız market barkodu alınır.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:okibi/services/barcode_reader.dart';

void main() {
  const digits = '8690504158912';

  test('QR ve code128 içindeki rakamlar barkod sayılmaz', () {
    for (final format in [BarcodeFormat.qrCode, BarcodeFormat.code128]) {
      expect(
        firstRetailBarcode([Barcode(rawValue: digits, format: format)]),
        isNull,
        reason: '$format',
      );
    }
  });

  test('EAN ve UPC kabul edilir', () {
    for (final format in [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ]) {
      expect(
        firstRetailBarcode([
          const Barcode(rawValue: '11111111', format: BarcodeFormat.qrCode),
          Barcode(rawValue: digits, format: format),
        ]),
        digits,
        reason: '$format',
      );
    }
  });
}
