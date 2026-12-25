// Okibi'nin kendi kamera ekranı: önizleme, çerçeve, ipucu ve deklanşör.
// Tek deklanşörle arka arkaya birkaç kare çekip geri döner; geri basılırsa null.
// "Galeri" düğmesi hazır bir fotoğrafı seçtirip kırptırır.

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/label_reader.dart';
import '../services/photo_picker.dart';
import '../widgets/night_only.dart';
import 'label_crop_screen.dart';

class LabelCameraScreen extends StatefulWidget {
  const LabelCameraScreen({super.key});

  /// Tek deklanşörde çekilen kare sayısı; biri bulanıksa diğerleri yeter.
  static const frameCount = 3;

  @override
  State<LabelCameraScreen> createState() => _LabelCameraScreenState();
}

// Yaşam döngüsü sırası:
// 1) Uygulama öne çıkmaktan düşünce (inactive) kamera bırakılır ve not alınır.
// 2) Dönünce (resumed) kamerayı bıraktıysak ya da arka plana gidildiyse (paused)
//    yeniden açılır. Bildirim perdesi paused yapmaz, yalnız inactive yapar.
// 3) Fotoğraf çekilirken kamera bırakılmaz.
// 4) Galeri ya da kırpma açıkken kamera kapalıdır; vazgeçilince yeniden açılır.
// 5) İzin penceresi açıkken henüz kamera yoktur; bu yüzden döngüye girmez.
class _LabelCameraScreenState extends State<LabelCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error; // ekranda gösterilecek hata metni
  bool _taking = false;
  bool _picking = false; // galeri ya da kırpma ekranı açık mı
  bool _wasPaused = false; // gerçekten arka plana gidildi mi
  bool _released = false; // inactive olunca açık kamerayı biz mi kapattık
  bool _starting = false; // başlatma sürerken ikinci kez başlatma
  bool _torch = false; // fener açık mı
  bool _round = false; // yuvarlak paket kipi
  double _zoom = 1;
  double _zoomAtStart = 1; // iki parmak hareketi başlarkenki yakınlık
  double _maxZoom = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(PhotoPicker.instance.deleteLost());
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
        // Küçük etiket yazısı için yüksek çözünürlük.
        ResolutionPreset.ultraHigh,
        enableAudio: false,
      );
      await controller.initialize();
      final maxZoom = await controller.getMaxZoomLevel();
      if (!mounted || _picking) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
        _zoom = 1;
        _maxZoom = maxZoom;
        _torch = false;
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
    if (_picking) return; // kamera zaten kapalı
    if (state == AppLifecycleState.inactive) {
      // Fotoğraf çekilirken kamerayı kapatma.
      if (_taking) return;
      final old = _controller;
      if (old != null) _released = true;
      _controller = null;
      old?.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed) {
      // Yalnızca kamera bizce bırakıldıysa ya da arka plandan dönüldüyse başlat.
      if ((_wasPaused || _released) && _controller == null && !_starting) {
        _startCamera();
      }
      _wasPaused = false;
      _released = false;
    }
  }

  // Fener: karanlıkta ya da küçük yazıda işe yarar, parlak pakette yansıma yapabilir.
  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _torch = !_torch);
    } catch (_) {
      // Feneri olmayan cihazda düğme etkisiz kalır.
    }
  }

  // Dokunulan yere odaklan; [point] önizlemede 0-1 arası konum.
  Future<void> _focusAt(Offset point) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setFocusPoint(point);
      await controller.setExposurePoint(point);
    } catch (_) {
      // Desteklemeyen cihazda dokunma etkisiz kalır.
    }
  }

  // İki parmakla yakınlaştırma.
  Future<void> _zoomTo(double zoom) async {
    final controller = _controller;
    if (controller == null) return;
    final value = zoom.clamp(1.0, _maxZoom);
    if (value == _zoom) return;
    _zoom = value;
    try {
      await controller.setZoomLevel(value);
    } catch (_) {
      // Desteklemeyen cihazda yakınlaştırma olmaz.
    }
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    final paths = <String>[];
    try {
      for (var i = 0; i < LabelCameraScreen.frameCount; i++) {
        paths.add((await controller.takePicture()).path);
      }
    } catch (_) {
      // İlk kareden sonraki hata: eldeki kareler kullanılır.
    }
    final photo = LabelPhoto(paths, isRound: _round);
    if (!mounted) {
      // Ekran kapanmışsa fotoğraflar cihazda kalmasın.
      photo.delete();
      return;
    }
    if (paths.isEmpty) {
      setState(() => _taking = false);
      _showError(AppStrings.unexpectedError);
      return;
    }
    Navigator.of(context).pop(photo);
  }

  // Galeriden fotoğraf seçtirir ve kırptırır; vazgeçilirse kameraya dönülür.
  Future<void> _pickFromGallery() async {
    if (_taking || _picking) return;
    final old = _controller;
    setState(() {
      _picking = true;
      _controller = null;
    });
    unawaited(old?.dispose());

    String? chosen; // okunacak fotoğraf
    try {
      final picked = await PhotoPicker.instance.pick();
      if (picked != null) {
        if (mounted) {
          chosen = await Navigator.of(context).push<String>(
            MaterialPageRoute(
              builder: (_) => NightOnly(child: LabelCropScreen(path: picked)),
            ),
          );
        }
        // Vazgeçildi: geçici kopya cihazda kalmasın.
        if (chosen == null) LabelPhoto([picked]).delete();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.photoNotOpened)),
        );
      }
    }
    if (!mounted) {
      if (chosen != null) LabelPhoto([chosen]).delete();
      return;
    }
    if (chosen != null) {
      Navigator.of(context).pop(LabelPhoto([chosen]));
      return;
    }
    setState(() => _picking = false);
    // İzin verilmediyse ya da kamera açılamadıysa yazısı ekranda kalır.
    if (_error == null) _startCamera();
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
            // Galeri sol altta; kamera açılamasa da kullanılabilir.
            SafeArea(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 32),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(8),
                    ),
                    onPressed: _taking || _picking ? null : _pickFromGallery,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_library_outlined, size: 32),
                        SizedBox(height: 4),
                        Text(AppStrings.gallery),
                      ],
                    ),
                  ),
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
      // Dokunarak odaklama ve iki parmakla yakınlaştırma önizleme üstünde.
      Center(
        child: CameraPreview(
          controller,
          child: LayoutBuilder(
            builder: (context, size) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (tap) => _focusAt(
                Offset(
                  (tap.localPosition.dx / size.maxWidth).clamp(0.0, 1.0),
                  (tap.localPosition.dy / size.maxHeight).clamp(0.0, 1.0),
                ),
              ),
              onScaleStart: (_) => _zoomAtStart = _zoom,
              onScaleUpdate: (details) => _zoomTo(_zoomAtStart * details.scale),
              child: _round ? _buildGuides() : const SizedBox.expand(),
            ),
          ),
        ),
      ),
      // Mor çerçeve: etiketin İçindekiler bölümü buraya gelmeli.
      if (!_round)
        IgnorePointer(
          child: Center(
            child: FractionallySizedBox(
              widthFactor: 0.85,
              heightFactor: 0.4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.night.accent, width: 3),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      // Sağ üstte fener.
      SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: IconButton(
            tooltip: AppStrings.torch,
            color: Colors.white,
            icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
            onPressed: _toggleTorch,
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
            child: Text(
              _taking
                  ? AppStrings.holdStill
                  : _round
                  ? AppStrings.roundHint
                  : AppStrings.cameraHint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilterChip(
                  label: const Text(AppStrings.roundPackage),
                  selected: _round,
                  onSelected: (value) => setState(() => _round = value),
                ),
                const SizedBox(height: 8),
                IconButton(
                  tooltip: AppStrings.takePhoto,
                  iconSize: 72,
                  color: Colors.white,
                  icon: const Icon(Icons.circle_outlined),
                  onPressed: _taking ? null : _takePicture,
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  // Şişenin iki kenarının oturacağı çizgiler (önizleme genişliğinin %10 ve %90'ı).
  Widget _buildGuides() {
    Widget line() => Container(width: 2, color: Colors.white);
    return Row(
      children: [
        const Spacer(flex: 1),
        line(),
        const Spacer(flex: 8),
        line(),
        const Spacer(flex: 1),
      ],
    );
  }
}
