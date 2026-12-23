// Galeriden seçme ve kırpma ekranı (SPEC 1.17): sahte galeri ve sahte kamera.
import 'dart:io';
import 'dart:ui' as ui;

// Sahte kamera için; camera paketiyle birlikte zaten geliyor.
// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/screens/label_camera_screen.dart';
import 'package:okibi/screens/label_crop_screen.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/photo_crop.dart';
import 'package:okibi/services/photo_picker.dart';

// Kamera izni verilmemiş telefon.
class _DeniedCamera extends CameraPlatform {
  int asked = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async {
    asked++;
    throw CameraException('CameraAccessDenied', '');
  }
}

class _FakePicker implements PhotoPicker {
  _FakePicker(this.path, {this.error});

  final String? path;
  final Object? error;
  int lostChecks = 0;

  @override
  Future<String?> pick() async => error != null ? throw error! : path;

  @override
  Future<void> deleteLost() async => lostChecks++;
}

void main() {
  late Directory folder;
  late _DeniedCamera camera;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('okibi_galeri');
    CameraPlatform.instance = camera = _DeniedCamera();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  // Dosya ve resim işleri gerçek zamanda ilerler; arada ekran yenilenir.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  // 400x200 boyunda gerçek bir resim dosyası.
  Future<String> photo(WidgetTester tester) async {
    final path = '${folder.path}/secilen.png';
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.white, BlendMode.src);
      final image = await recorder.endRecording().toImage(400, 200);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(data!.buffer.asUint8List());
    });
    return path;
  }

  // Kamera ekranını açar; dönen fotoğraf [results] listesine düşer.
  Future<List<LabelPhoto?>> open(WidgetTester tester) async {
    final results = <LabelPhoto?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.night(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await Navigator.of(context).push<LabelPhoto>(
                MaterialPageRoute(builder: (_) => const LabelCameraScreen()),
              ),
            ),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await settle(tester);
    return results;
  }

  Future<void> pick(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.gallery));
    await settle(tester);
  }

  testWidgets('kamera izni yokken de galeriden seçilir; kırpmadan okunur', (
    tester,
  ) async {
    final path = await photo(tester);
    PhotoPicker.instance = _FakePicker(path);
    final results = await open(tester);
    expect(find.text(AppStrings.cameraPermissionNeeded), findsOneWidget);

    await pick(tester);
    expect(find.text(AppStrings.cropHint), findsOneWidget);
    await tester.tap(find.text(AppStrings.readLabel));
    await settle(tester);

    expect(results.single!.paths, [path]);
    expect(results.single!.isRound, isFalse);
    expect(File(path).existsSync(), isTrue); // okuyucu okuyunca siler
  });

  testWidgets('kırpınca küçük resim döner, ilk kopya silinir', (tester) async {
    final path = await photo(tester);
    PhotoPicker.instance = _FakePicker(path);
    final results = await open(tester);
    await pick(tester);

    // Sağ alt köşe ortaya sürüklenir: genişlik ve yükseklik yarıya iner.
    final box = tester.getRect(
      find.descendant(
        of: find.byType(LabelCropScreen),
        matching: find.byType(RawImage),
      ),
    );
    await tester.dragFrom(
      box.bottomRight,
      Offset(-box.width / 2, -box.height / 2),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.readLabel));
    await settle(tester);

    final cropped = results.single!.paths.single;
    expect(cropped, isNot(path));
    expect(File(path).existsSync(), isFalse);
    await tester.runAsync(() async {
      final image = await decodePhoto(File(cropped).readAsBytesSync());
      expect((image.width, image.height), (200, 100));
    });
  });

  testWidgets('kırpmadan geri dönünce kopya silinir, kamera ekranı kalır', (
    tester,
  ) async {
    final path = await photo(tester);
    PhotoPicker.instance = _FakePicker(path);
    final results = await open(tester);
    await pick(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.byType(LabelCameraScreen), findsOneWidget);
    expect(results, isEmpty);
    expect(File(path).existsSync(), isFalse);
    // İzin bir daha sorulmaz, düğme yeniden kullanılabilir.
    expect(camera.asked, 1);
    await pick(tester);
    expect(find.byType(LabelCropScreen), findsOneWidget);
  });

  testWidgets('galeriden vazgeçince kamera ekranı kalır', (tester) async {
    PhotoPicker.instance = _FakePicker(null);
    final results = await open(tester);
    await pick(tester);
    expect(find.byType(LabelCropScreen), findsNothing);
    expect(find.byType(LabelCameraScreen), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('galeri hata verirse yazı çıkar', (tester) async {
    PhotoPicker.instance = _FakePicker(null, error: Exception('galeri'));
    await open(tester);
    await pick(tester);
    expect(find.text(AppStrings.photoNotOpened), findsOneWidget);
    expect(find.byType(LabelCameraScreen), findsOneWidget);
  });

  testWidgets('bozuk dosyada uygulama kapanmaz, yazı çıkar', (tester) async {
    final path = '${folder.path}/bozuk.jpg';
    File(path).writeAsStringSync('resim değil');
    PhotoPicker.instance = _FakePicker(path);
    await open(tester);
    await pick(tester);
    expect(find.text(AppStrings.photoNotOpened), findsOneWidget);
    expect(find.text(AppStrings.readLabel), findsNothing);
  });

  testWidgets('kamera ekranı açılınca sahipsiz kopyalar silinir', (
    tester,
  ) async {
    final picker = _FakePicker(null);
    PhotoPicker.instance = picker;
    await open(tester);
    expect(picker.lostChecks, 1);
  });
}
