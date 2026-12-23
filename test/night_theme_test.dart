// Mor Gece tasarımı: hareketli arka plan, ana sayfa ve sonuç kartı.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';
import 'package:okibi/widgets/motion.dart';
import 'package:okibi/widgets/night_background.dart';
import 'package:okibi/widgets/result_card.dart';

int get _userId => AuthService.instance.currentUser!.id;

Future<void> _addRecord(String name, ResultStatus status) =>
    HistoryStore.instance.add(
      _userId,
      ScanRecord(
        createdAt: DateTime(2026, 12, 23, 14, 10),
        source: ScanSource.barcode,
        productName: name,
        status: status,
        reasons: const [],
      ),
    );

Future<void> _openShell(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.night(), home: const MainShell()),
  );
  await tester.pumpAndSettle();
}

Future<void> _goTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    AuthService.instance = AuthService(InMemoryUserStore());
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    await AuthService.instance.register('test1', 'Test1234', 'Test1234');
    await AuthService.instance.login('test1', 'Test1234');
  });

  group('hareketli arka plan', () {
    tearDown(() => loopingAnimations = false);

    Future<void> show(WidgetTester tester, {required bool reduceMotion}) {
      return tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: const NightBackground(child: Text('içerik')),
          ),
        ),
      );
    }

    testWidgets('sürekli hareket eder ve içeriği gösterir', (tester) async {
      loopingAnimations = true;
      await show(tester, reduceMotion: false);
      await tester.pump(const Duration(seconds: 30));

      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text('içerik'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('telefonda hareket azaltma açıksa durur', (tester) async {
      loopingAnimations = true;
      await show(tester, reduceMotion: true);
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('ana sayfa seçili hassasiyetleri gösterir ve güncellenir', (
    tester,
  ) async {
    await ProfileStore.instance.save(_userId, {'gluten'});
    await _openShell(tester);
    expect(find.text('Gluten'), findsOneWidget);
    expect(find.text('Laktoz'), findsNothing);

    await _goTab(tester, AppStrings.tabProfile);
    await tester.tap(find.text('Laktoz'));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    await _goTab(tester, AppStrings.tabHome);

    expect(find.text('Laktoz'), findsOneWidget);
  });

  testWidgets('çok hassasiyet seçiliyse dördü ve kalan sayısı yazar', (
    tester,
  ) async {
    await ProfileStore.instance.save(_userId, {
      for (final s in AppStrings.sensitivities) s.id,
    });
    await _openShell(tester);

    expect(find.byType(Chip), findsNWidgets(5));
    expect(
      find.text('+${AppStrings.sensitivities.length - 4}'),
      findsOneWidget,
    );
  });

  testWidgets('ana sayfada son iki tarama görünür ve açılır', (tester) async {
    await _openShell(tester);
    expect(find.text(AppStrings.recentScans), findsNothing);

    await _addRecord('Birinci', ResultStatus.safe);
    await _addRecord('İkinci', ResultStatus.caution);
    await _addRecord('Üçüncü', ResultStatus.danger);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.recentScans), findsOneWidget);
    expect(find.text('Üçüncü'), findsOneWidget);
    expect(find.text('İkinci'), findsOneWidget);
    expect(find.text('Birinci'), findsNothing);

    await tester.ensureVisible(find.text('Üçüncü'));
    await tester.tap(find.text('Üçüncü'));
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
  });

  testWidgets('sonuç kartı her nedeni ayrı satırda yazar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.night(),
        home: const Scaffold(
          body: ResultCard(
            status: ResultStatus.danger,
            title: AppStrings.resultDanger,
            detail: 'birinci neden\nikinci neden',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('birinci neden'), findsOneWidget);
    expect(find.text('ikinci neden'), findsOneWidget);
  });
}
