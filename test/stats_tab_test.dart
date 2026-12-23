// İstatistik sekmesi ve Ana sayfadaki sonuç sayıları kutusu (SPEC 1.16).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/stats_tab.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/widgets/stat_bars.dart';

import 'helpers.dart';

String get _userId => AuthService.instance.currentUser!.id;

Future<String> _add(
  ResultStatus status, {
  List<String>? foundFor = const [],
  int daysAgo = 0,
}) => HistoryStore.instance.add(
  _userId,
  ScanRecord(
    createdAt: DateTime.now().subtract(Duration(days: daysAgo)),
    source: ScanSource.label,
    status: status,
    reasons: const [],
    foundFor: foundFor,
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

Finder _in(Type parent, String text) =>
    find.descendant(of: find.byType(parent), matching: find.text(text));

// Depoyu okumak hep hata verir.
class _BrokenStore extends InMemoryHistoryStore {
  @override
  Future<List<ScanRecord>> list(String userId) async => throw Exception('x');
}

void main() {
  setUp(() async {
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
  });

  testWidgets('Ana sayfada üç sütun kendi sayısını gösterir', (tester) async {
    await _add(ResultStatus.safe);
    await _add(ResultStatus.safe);
    await _add(ResultStatus.safe);
    await _add(ResultStatus.caution);
    await _add(ResultStatus.danger);
    await _add(ResultStatus.danger);
    await _openShell(tester);
    for (final (label, count) in [
      (AppStrings.filterSafe, '3'),
      (AppStrings.resultCaution, '1'),
      (AppStrings.resultDanger, '2'),
    ]) {
      final column = find.ancestor(
        of: _in(StatusColumns, label),
        matching: find.byType(StatusColumn),
      );
      expect(
        find.descendant(of: column, matching: find.text(count)),
        findsOneWidget,
      );
    }
  });

  testWidgets('hiç tarama yoksa Ana sayfada kutu yoktur', (tester) async {
    await _openShell(tester);
    expect(find.byType(StatusColumns), findsNothing);
  });

  testWidgets('kutuya dokununca İstatistik sekmesi açılır', (tester) async {
    await _add(ResultStatus.safe);
    await _openShell(tester);
    await tester.ensureVisible(find.byType(StatusColumns));
    await tester.tap(find.byType(StatusColumns));
    await tester.pumpAndSettle();
    expect(find.byType(StatusColumns), findsNothing);
    expect(_in(StatsTab, AppStrings.topTriggers), findsOneWidget);
    expect(_in(AppBar, AppStrings.tabStats), findsOneWidget);
  });

  testWidgets('İstatistik uyarı verenleri adıyla listeler', (tester) async {
    await _add(ResultStatus.danger, foundFor: ['gluten', 'own:tarçın']);
    await _add(ResultStatus.danger, foundFor: ['gluten']);
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(TriggerBar, 'Gluten'), findsOneWidget);
    expect(_in(TriggerBar, 'Tarçın'), findsOneWidget);
    final gluten = tester.getTopLeft(find.text('Gluten')).dy;
    expect(gluten, lessThan(tester.getTopLeft(find.text('Tarçın')).dy));
  });

  testWidgets('yeni tarama ve silme sayıları değiştirir', (tester) async {
    final id = await _add(ResultStatus.danger, foundFor: ['gluten']);
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(StatsTab, 'Gluten'), findsOneWidget);
    await _add(ResultStatus.safe);
    await HistoryStore.instance.delete(_userId, id);
    await tester.pumpAndSettle();
    expect(_in(StatsTab, 'Gluten'), findsNothing);
    expect(_in(StatsTab, AppStrings.noTriggers), findsOneWidget);
  });

  testWidgets('Son 30 gün seçilince eski kayıt sayılmaz', (tester) async {
    await _add(ResultStatus.danger, foundFor: ['milk'], daysAgo: 40);
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(StatsTab, 'Süt'), findsOneWidget);
    await tester.tap(find.text(AppStrings.last30Days));
    await tester.pumpAndSettle();
    expect(_in(StatsTab, 'Süt'), findsNothing);
    expect(_in(StatsTab, AppStrings.noScansInPeriod), findsOneWidget);
    // Seçim geri alınabilir.
    await tester.tap(find.text(AppStrings.filterAll));
    await tester.pumpAndSettle();
    expect(_in(StatsTab, 'Süt'), findsOneWidget);
  });

  testWidgets('eski uyarılarda bilgi olmadığı yazar', (tester) async {
    await _add(ResultStatus.danger, foundFor: null);
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(StatsTab, AppStrings.withoutDetail(1)), findsOneWidget);
    // "Uyarı veren yok" denmez: vardı, yalnız hangisi bilinmiyor.
    expect(_in(StatsTab, AppStrings.noTriggers), findsNothing);
  });

  testWidgets('hiç tarama yoksa ve okunamazsa yazı çıkar', (tester) async {
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(StatsTab, AppStrings.historyEmpty), findsOneWidget);

    HistoryStore.instance = _BrokenStore();
    await tester.pumpWidget(const SizedBox());
    await _openShell(tester);
    await _goTab(tester, AppStrings.tabStats);
    expect(_in(StatsTab, AppStrings.unexpectedError), findsOneWidget);
  });

  testWidgets('dar ekranda ve büyük yazıda taşma olmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _add(
      ResultStatus.danger,
      foundFor: ['tree_nuts', 'own:${'uzun madde ' * 3}'.trim()],
    );
    await _openShell(tester); // taşma olursa test kendiliğinden düşer
    await _goTab(tester, AppStrings.tabStats);
    expect(find.byType(TriggerBar), findsNWidgets(2));
  });
}
