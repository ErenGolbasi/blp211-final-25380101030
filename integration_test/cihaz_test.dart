// Gerçek cihazda ya da simülatörde çalışan test (Android ve iOS):
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/cihaz_test.dart
//
// Yazı okuma, çeviri, barkod sorgusu, ses ve Firebase bağlantısı gerçektir.
// Hesap ve geçmiş bellektedir: Firebase'e hiçbir kayıt yazılmaz.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/main.dart' as app;
import 'package:okibi/screens/login_screen.dart';
import 'package:okibi/screens/onboarding_screen.dart';
import 'package:okibi/services/account_store.dart';
import 'package:okibi/services/auth_backend.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/barcode_reader.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/mlkit_translator.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/wallet_store.dart';
import 'package:okibi/widgets/motion.dart';

/// Kamera yerine hazır numara verir; ürün sorgusu gerçektir.
class _FixedBarcode implements BarcodeReader {
  @override
  Future<String?> scan(BuildContext context) async => '8690526095417';
}

/// Kamera yerine çizilmiş bir etiket verir; yazıyı gerçek ML Kit okur.
class _DrawnLabel extends MlKitLabelReader {
  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) async => LabelPhoto([
    await _drawLabel(
      'İçindekiler: Buğday unu, şeker, bitkisel yağ (palm), kakao tozu, '
      'nişasta, yağsız süt tozu, tuz. Eser miktarda fındık içerebilir.',
    ),
  ]);
}

Future<String> _drawLabel(String text) async {
  const size = Size(1200, 800);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = Colors.white);
  TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black, fontSize: 48, height: 1.5),
      ),
      textDirection: TextDirection.ltr,
    )
    ..layout(maxWidth: size.width - 120)
    ..paint(canvas, const Offset(60, 80));
  final image = await recorder.endRecording().toImage(1200, 800);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('${Directory.systemTemp.path}/etiket.png');
  await file.writeAsBytes(png!.buffer.asUint8List());
  return file.path;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  loopingAnimations = false; // yoksa pumpAndSettle hiç bitmez

  // Android'de bu çağrı bazı emülatörlerde takılıyor; görüntü yalnız iOS'ta alınır.
  Future<void> shot(WidgetTester tester, String name) async {
    if (Platform.isAndroid) return;
    await tester.pumpAndSettle();
    await binding.takeScreenshot(name);
  }

  /// İnternet ve model indirme sürebilir: yazı görünene kadar bekler.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    final end = DateTime.now().add(const Duration(seconds: 120));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) fail('Görünmedi: $finder');
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await waitFor(tester, find.text(text));
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  testWidgets('Firebase bağlanır: kayıtsız hesap reddedilir', (tester) async {
    await app.main();
    await waitFor(tester, find.byType(LoginScreen));
    await shot(tester, '1_giris');
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'kayitsiz-hesap@example.com');
    await tester.enterText(fields.at(1), 'Yanlis1234');
    // Klavye açıkken düğme ekranın dışında kalabilir.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, AppStrings.login);
    // Bu yazı yalnız sunucu cevap verince çıkar; bağlantı yoksa başka yazı var.
    await waitFor(tester, find.text(AppStrings.loginError));
  });

  testWidgets('hesap, tanıtım, barkod, etiket, ses ve geçmiş', (tester) async {
    final backend = InMemoryAuthBackend();
    AuthService.instance = AuthService(backend, InMemoryAccountStore());
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    WalletStore.instance = InMemoryWalletStore();
    BarcodeReader.instance = _FixedBarcode();
    LabelReader.instance = _DrawnLabel();
    const email = 'ornek@example.com';
    await AuthService.instance.register(email, 'Test1234', 'Test1234');
    backend.verifyEmail(email);
    await AuthService.instance.confirmVerified();

    await tester.pumpWidget(const app.MyApp(key: ValueKey('örnek hesap')));
    await waitFor(tester, find.text(AppStrings.consentText));
    await tester.enterText(find.byType(TextField), 'Deniz');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, AppStrings.consentText);
    await tapText(tester, AppStrings.continueLabel);

    // Tanıtım
    await waitFor(tester, find.byType(OnboardingScreen));
    await tapText(tester, AppStrings.continueLabel);
    await tapText(tester, 'Gluten');
    await shot(tester, '2_tanitim');
    await tapText(tester, AppStrings.introContinueWith(1));
    await tapText(tester, AppStrings.introSkip);
    await shot(tester, '3_ana_sayfa');

    // Barkod: Open Food Facts sorgusu ve telefonda çeviri
    await tapText(tester, AppStrings.scanBarcode);
    await waitFor(tester, find.text(AppStrings.resultDanger));
    expect(find.textContaining('Eti Karam'), findsWidgets);
    expect(find.text(AppStrings.translationFailedLine), findsNothing);
    await shot(tester, '4_barkod_sonucu');

    // Ses kaydı çalar ve durur
    // (pumpAndSettle kullanılmaz: ses bitene kadar bekler, "Durdur" kaybolur)
    await tester.tap(find.text(AppStrings.readAloud));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text(AppStrings.stopReading).evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(seconds: 1)); // bir süre çalsın
    await tester.tap(find.text(AppStrings.stopReading));
    await waitFor(tester, find.text(AppStrings.readAloud));
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Etiket: ML Kit yazıyı okur
    await tapText(tester, AppStrings.scanLabel);
    await waitFor(tester, find.text(AppStrings.skip));
    await tapText(tester, AppStrings.skip);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.textContaining('Buğday unu'), findsWidgets);
    await shot(tester, '5_etiket_sonucu');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Geçmiş ve açık tema
    await tapText(tester, AppStrings.tabHistory);
    expect(find.textContaining('Eti Karam'), findsWidgets);
    await shot(tester, '6_gecmis');
  });

  testWidgets('İngilizce metin telefonda Türkçeye çevrilir', (tester) async {
    final text = await MlKitTranslator().toTurkish('sugar, milk powder, salt');
    expect(text.toLowerCase(), contains('süt'));
  }, timeout: const Timeout(Duration(minutes: 4)));
}
