// Etiket tarama akışı: sahte okuyucuyla kamera ve OCR kullanılmaz.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/screens/label_scan_screen.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';

class FakeLabelReader implements LabelReader {
  FakeLabelReader({
    this.path = 'x.jpg',
    this.text = '',
    this.takeError,
    this.readError,
    this.gate,
  });

  final String? path;
  final String text;
  final Object? takeError;
  final Object? readError;
  final Completer<String>? gate;

  @override
  Future<String?> takePhoto() async {
    if (takeError != null) throw takeError!;
    return path;
  }

  @override
  Future<String> readText(String photoPath) async {
    if (readError != null) throw readError!;
    if (gate != null) return gate!.future;
    return text;
  }
}

void main() {
  setUp(() async {
    AuthService.instance = AuthService(InMemoryUserStore());
    ProfileStore.instance = InMemoryProfileStore();
    await AuthService.instance.register('ayse', 'Test1234', 'Test1234');
    await AuthService.instance.login('ayse', 'Test1234');
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
    });
  });

  // Kabuğu açar, Etiket tara'ya dokunur; sözlük yüklemesi için runAsync.
  Future<void> scan(
    WidgetTester tester,
    LabelReader reader, {
    bool settle = true,
  }) async {
    LabelReader.instance = reader;
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const MainShell()),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.scanLabel));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('buğday unu kırmızı sonuç verir (K3)', (tester) async {
    await scan(
      tester,
      FakeLabelReader(text: 'İçindekiler: buğday unu, şeker, tuz.'),
    );
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
  });

  testWidgets('vazgeçilirse hiçbir şey açılmaz', (tester) async {
    await scan(tester, FakeLabelReader(path: null));
    expect(find.byType(LabelScanScreen), findsNothing);
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.text(AppStrings.scanLabel), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('boş metin sarı ve okunamadı verir', (tester) async {
    await scan(tester, FakeLabelReader(text: ''));
    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.textContaining(AppStrings.unreadableText), findsOneWidget);
  });

  void expectErrorOnHome(WidgetTester tester) {
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(AppStrings.scanLabel),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  }

  testWidgets('readText hatası Ana sayfada hata gösterir', (tester) async {
    await scan(
      tester,
      FakeLabelReader(readError: Exception('ocr')),
      settle: false,
    );
    // Gerçek zaman tanı, sonra animasyonu ilerlet (SnackBar 4 sn görünür).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expectErrorOnHome(tester);
  });

  testWidgets('takePhoto hatası Ana sayfada hata gösterir', (tester) async {
    await scan(tester, FakeLabelReader(takeError: Exception('kamera')));
    expectErrorOnHome(tester);
  });

  testWidgets('okuma sürerken geri dönülürse istisna olmaz', (tester) async {
    final gate = Completer<String>();
    await scan(tester, FakeLabelReader(gate: gate), settle: false);
    expect(find.byType(LabelScanScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      gate.complete('buğday unu');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ResultScreen), findsNothing);
  });
}
