// Galeriden seçilen fotoğrafı kırpma ekranı. "Etiketi oku" okunacak dosyanın
// yoluyla, geri tuşu null ile döner.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/label_reader.dart';
import '../services/photo_crop.dart';

class LabelCropScreen extends StatefulWidget {
  const LabelCropScreen({super.key, required this.path});

  /// Fotoğrafın geçici kopyası. Kırpılırsa silinir, yerine yenisi döner.
  final String path;

  @override
  State<LabelCropScreen> createState() => _LabelCropScreenState();
}

class _LabelCropScreenState extends State<LabelCropScreen> {
  static const Rect _whole = Rect.fromLTRB(0, 0, 1, 1);

  ui.Image? _image; // null: henüz açılmadı
  bool _failed = false;
  bool _saving = false;

  // Çerçeve, fotoğrafa göre 0-1 arası oranlarla durur; ekran boyu değişse de
  // aynı yeri gösterir.
  Rect _part = _whole;
  CropGrip? _grip; // parmağın tuttuğu yer

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final image = await decodePhoto(await File(widget.path).readAsBytes());
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _image = image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _done() async {
    // Kırpılmadıysa fotoğraf olduğu gibi okunur.
    if (_part == _whole) {
      Navigator.of(context).pop(widget.path);
      return;
    }
    setState(() => _saving = true);
    final cropped = '${widget.path}.crop.png';
    try {
      await File(cropped).writeAsBytes(await cropPhoto(_image!, _part));
      if (!mounted) {
        LabelPhoto([cropped]).delete();
        return;
      }
      LabelPhoto([widget.path]).delete();
      Navigator.of(context).pop(cropped);
    } catch (_) {
      LabelPhoto([cropped]).delete();
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.unexpectedError)));
    }
  }

  // Oranları ekrandaki piksellere çevirir.
  Rect _frame(Size size) => Rect.fromLTRB(
    _part.left * size.width,
    _part.top * size.height,
    _part.right * size.width,
    _part.bottom * size.height,
  );

  void _drag(Offset delta, Size size) {
    final grip = _grip;
    if (grip == null || _saving) return;
    final frame = dragCrop(_frame(size), grip, delta, bounds: size);
    setState(() {
      _part = Rect.fromLTRB(
        frame.left / size.width,
        frame.top / size.height,
        frame.right / size.width,
        frame.bottom / size.height,
      );
    });
  }

  Widget _photo(ui.Image image) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Köşeler rahat tutulsun ve kenardan "geri" hareketine
        // karışmasın diye fotoğrafın çevresinde boşluk bırakılır.
        const margin = 32.0;
        final size = applyBoxFit(
          BoxFit.contain,
          Size(image.width.toDouble(), image.height.toDouble()),
          Size(
            constraints.maxWidth - 2 * margin,
            constraints.maxHeight - 2 * margin,
          ),
        ).destination;
        const offset = Offset(margin, margin);
        return Center(
          child: GestureDetector(
            key: const Key('kirpma'),
            behavior: HitTestBehavior.opaque,
            // down: parmağın ilk değdiği yer hesaba katılır.
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: (details) =>
                _grip = gripAt(_frame(size), details.localPosition - offset),
            onPanUpdate: (details) => _drag(details.delta, size),
            onPanEnd: (_) => _grip = null,
            child: Padding(
              padding: const EdgeInsets.all(margin),
              child: SizedBox.fromSize(
                size: size,
                child: CustomPaint(
                  foregroundPainter: _FramePainter(_frame(size)),
                  child: RawImage(image: image, fit: BoxFit.fill),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return PopScope(
      canPop: !_saving, // kaydederken geri gidilemez
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(foregroundColor: Colors.white),
        body: SafeArea(
          child: Column(
            children: [
              if (!_failed)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    AppStrings.cropHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              Expanded(
                child: _failed
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            AppStrings.photoNotOpened,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ),
                      )
                    : image == null
                    ? const Center(child: CircularProgressIndicator())
                    : _photo(image),
              ),
              if (image != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: FilledButton(
                    onPressed: _saving ? null : _done,
                    child: const Text(AppStrings.readLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Çerçevenin dışını karartır; kenarlarını ve köşe tutamaçlarını çizer.
class _FramePainter extends CustomPainter {
  const _FramePainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    // İki dikdörtgenin farkı: yalnız çerçevenin dışı boyanır.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(frame),
      Paint()..color = const Color(0xA6000000),
    );
    canvas.drawRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.night.accent,
    );
    final handle = Paint()..color = Colors.white;
    for (final corner in [
      frame.topLeft,
      frame.topRight,
      frame.bottomLeft,
      frame.bottomRight,
    ]) {
      canvas.drawCircle(corner, 9, handle);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}
