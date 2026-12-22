// Barkod okuma ekranı: kamera görüntüsü, çerçeve ve ipucu.
// Barkod okununca numarayla geri döner; geri basılırsa null döner.

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/barcode_reader.dart';

class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key});

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> {
  bool _done = false; // barkod bir kez alınır

  // Kamera her barkod gördüğünde çağrılır.
  void _onDetect(BarcodeCapture capture) {
    // Ekran kapanırken gelen okuma alttaki sayfayı kapatmasın.
    if (_done || !mounted || !ModalRoute.of(context)!.isCurrent) return;
    final barcode = firstProductBarcode(
      capture.barcodes.map((b) => b.rawValue),
    );
    if (barcode == null) return;
    _done = true;
    Navigator.of(context).pop(barcode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Kamerayı paket kendisi açar, durdurur ve kapatır.
          MobileScanner(
            onDetect: _onDetect,
            errorBuilder: _buildError,
            // Çerçeve ve ipucu yalnız kamera görüntüsü varken çizilir.
            overlayBuilder: _buildOverlay,
          ),
          // Geri düğmesi sol üstte.
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                color: Colors.white,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // İzin reddedildiyse izin mesajı, diğer hatalarda genel mesaj.
  Widget _buildError(BuildContext context, MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          denied
              ? AppStrings.cameraPermissionNeeded
              : AppStrings.unexpectedError,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context, BoxConstraints constraints) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Mor çerçeve: barkod buraya gelmeli.
        Center(
          child: FractionallySizedBox(
            widthFactor: 0.85,
            heightFactor: 0.25,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.purple, width: 3),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        // İpucu yazısı koyu yarı saydam şeritte.
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              margin: const EdgeInsets.only(top: 56, left: 16, right: 16),
              padding: const EdgeInsets.all(12),
              color: Colors.black54,
              child: const Text(
                AppStrings.barcodeHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
