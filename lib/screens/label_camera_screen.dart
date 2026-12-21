// Okibi'nin kendi kamera ekranı: önizleme, çerçeve, ipucu ve deklanşör.
// Fotoğraf çekilince dosya yolu ile geri döner; geri basılırsa null döner.

import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';

class LabelCameraScreen extends StatefulWidget {
  const LabelCameraScreen({super.key});

  @override
  State<LabelCameraScreen> createState() => _LabelCameraScreenState();
}

// Yaşam döngüsü sırası:
// 1) Uygulama arka plana gidince (inactive) kamera bırakılır.
// 2) Gerçekten arka plana gidildiyse (paused) not alınır; dönünce (resumed) kamera yeniden açılır.
// 3) Fotoğraf çekilirken kamera bırakılmaz.
// 4) İzin penceresi yalnızca inactive/resumed yapar, paused yapmaz; bu yüzden arka plan sayılmaz.
class _LabelCameraScreenState extends State<LabelCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error; // ekranda gösterilecek hata metni
  bool _taking = false;
  bool _wasPaused = false; // gerçekten arka plana gidildi mi
  bool _starting = false; // başlatma sürerken ikinci kez başlatma

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  // Arka kamerayı bulup başlatır.
  Future<void> _startCamera() async {
    if (_starting) return;
    _starting = true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showError(AppStrings.unexpectedError);
        return;
      }
      final description = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } on CameraException catch (e) {
      final denied = const {
        'CameraAccessDenied',
        'CameraAccessDeniedWithoutPrompt',
        'CameraAccessRestricted',
      }.contains(e.code);
      _showError(
        denied ? AppStrings.cameraPermissionNeeded : AppStrings.unexpectedError,
      );
    } catch (_) {
      _showError(AppStrings.unexpectedError);
    } finally {
      _starting = false;
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  // Uygulama arka plana gidince kamerayı bırak, dönünce yeniden aç.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      // Fotoğraf çekilirken kamerayı kapatma.
      if (_taking) return;
      final old = _controller;
      _controller = null;
      old?.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed) {
      // Yalnızca gerçekten arka plandan dönüldüyse yeniden başlat.
      if (_wasPaused && _controller == null && !_starting) _startCamera();
      _wasPaused = false;
    }
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) {
        // Ekran kapanmışsa fotoğraf cihazda kalmasın.
        final orphan = File(file.path);
        if (orphan.existsSync()) orphan.deleteSync();
        return;
      }
      Navigator.of(context).pop(file.path);
    } catch (_) {
      if (!mounted) return;
      setState(() => _taking = false);
      _showError(AppStrings.unexpectedError);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fotoğraf çekilirken geri gidilemez.
    return PopScope(
      canPop: !_taking,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_error != null)
              _buildError(_error!)
            else if (_controller == null)
              const Center(child: CircularProgressIndicator())
            else
              ..._buildCamera(_controller!),
            // Geri düğmesi sol üstte.
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _taking ? null : () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }

  List<Widget> _buildCamera(CameraController controller) {
    return [
      Center(child: CameraPreview(controller)),
      // Mor çerçeve: etiketin İçindekiler bölümü buraya gelmeli.
      Center(
        child: FractionallySizedBox(
          widthFactor: 0.85,
          heightFactor: 0.4,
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
              AppStrings.cameraHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
      // Deklanşör: çekerken kapalı.
      SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: IconButton(
              tooltip: AppStrings.takePhoto,
              iconSize: 72,
              color: Colors.white,
              icon: const Icon(Icons.circle_outlined),
              onPressed: _taking ? null : _takePicture,
            ),
          ),
        ),
      ),
    ];
  }
}
