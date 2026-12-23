// Etiket kamerası: uygulama öne dönünce kamera yeniden açılır.
import 'dart:async';

import 'package:camera/camera.dart';
// Sahte kamera için; camera paketiyle birlikte zaten geliyor.
// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/screens/label_camera_screen.dart';
import 'package:okibi/services/photo_picker.dart';

// Gerçek kamera yerine: kaç kez açıldığını ve kapatıldığını sayar.
class _FakeCamera extends CameraPlatform {
  int opened = 0;
  int closed = 0;
  Completer<void>? gate; // doluysa kamera açılışı bekler (izin penceresi)

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'arka',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async => ++opened;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async => await gate?.future;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          1920,
          1080,
          ExposureMode.auto,
          false,
          FocusMode.auto,
          false,
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      StreamController<DeviceOrientationChangedEvent>().stream;

  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 4;

  @override
  Widget buildPreview(int cameraId) => const SizedBox.expand();

  @override
  Future<void> dispose(int cameraId) async => closed++;
}

// Galeri [gate] tamamlanınca vazgeçilmiş gibi döner.
class _SlowPicker implements PhotoPicker {
  final Completer<String?> gate = Completer();

  @override
  Future<String?> pick() => gate.future;

  @override
  Future<void> deleteLost() async {}
}

// Yükleme çarkı hiç durmadığı için pumpAndSettle yerine birkaç kare ilerlet.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _send(WidgetTester tester, List<AppLifecycleState> states) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await _settle(tester);
  }
}

void main() {
  late _FakeCamera camera;

  setUp(() => CameraPlatform.instance = camera = _FakeCamera());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LabelCameraScreen()));
    await _settle(tester);
  }

  testWidgets('bildirim perdesi kapanınca kamera yeniden açılır', (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(CameraPreview), findsOneWidget);

    // Bildirim perdesi: yalnız inactive ve resumed gelir, paused gelmez.
    await _send(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);

    expect(camera.closed, 1);
    expect(camera.opened, 2);
    expect(find.byType(CameraPreview), findsOneWidget);
  });

  testWidgets('izin penceresi kamerayı ikinci kez başlatmaz', (tester) async {
    camera.gate = Completer<void>();
    await open(tester); // açılış sürüyor, henüz kamera yok
    await _send(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    camera.gate!.complete();
    await _settle(tester);

    expect(camera.opened, 1);
    expect(camera.closed, 0);
    expect(find.byType(CameraPreview), findsOneWidget);
  });

  testWidgets('galeri açıkken kamera kapalıdır, vazgeçince geri açılır', (
    tester,
  ) async {
    final picker = _SlowPicker();
    PhotoPicker.instance = picker;
    await open(tester);
    await tester.tap(find.text(AppStrings.gallery));
    // Galeri başka bir uygulama gibi öne gelir ve gider.
    await _send(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect((camera.opened, camera.closed), (1, 1));

    picker.gate.complete(null);
    await _settle(tester);
    expect((camera.opened, camera.closed), (2, 1));
    expect(find.byType(CameraPreview), findsOneWidget);
  });
}
