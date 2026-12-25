// Geçmişte arama, filtre, ad düzenleme, Güvenli ürünlerim ve uyarı (K9).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';

import 'helpers.dart';

// Profil hiç okunamaz.
class _BrokenProfileStore extends InMemoryProfileStore {
  @override
  Future<Set<String>> load(String userId) async => throw Exception('profil');
}

String get _userId => AuthService.instance.currentUser!.id;

ScanRecord _rec(
  String? name, {
  ResultStatus status = ResultStatus.safe,
  List<String>? checkedFor = const ['gluten'],
  bool favorite = false,
  String? barcode,
  int day = 1,
}) => ScanRecord(
  createdAt: DateTime(2026, 12, day),
  source: barcode == null ? ScanSource.label : ScanSource.barcode,
  productName: name,
  status: status,
  reasons: const [],
  checkedFor: checkedFor,
  favorite: favorite,
  barcode: barcode,
);

Future<String> _add(ScanRecord record) =>
    HistoryStore.instance.add(_userId, record);

Future<List<ScanRecord>> _history() => HistoryStore.instance.list(_userId);

Finder _tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder _chip(String label) => find.widgetWithText(ChoiceChip, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openHistory(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.night(), home: const MainShell()),
  );
  await _tap(tester, _tab(AppStrings.tabHistory));
}

// Taramadan yeni çıkmış sonuç sayfası.
Future<void> _openFresh(WidgetTester tester, ScanRecord record) async {
  final id = await _add(record);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.night(),
      home: ResultScreen(
        result: AnalysisResult(
          status: record.status,
          findings: const [],
          unreadable: false,
          noSensitivitiesSelected: false,
        ),
        reasons: const [],
        record: record.copyWith(id: id),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// Telefona gönderilen titreşimleri toplar.
List<Object?> _recordHaptics(WidgetTester tester) {
  final calls = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

void main() {
  setUp(() async {
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
    await ProfileStore.instance.save(_userId, {'gluten'});
  });

  testWidgets('arama ve filtre listeyi süzer', (tester) async {
    await _add(_rec('Sütlü çikolata', favorite: true));
    await _add(_rec('Pirinç patlağı', status: ResultStatus.caution));
    await _openHistory(tester);
    expect(find.byType(ListTile), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'sutlu');
    await tester.pumpAndSettle();
    expect(find.text('Sütlü çikolata'), findsOneWidget);
    expect(find.text('Pirinç patlağı'), findsNothing);

    await _tap(tester, _chip(AppStrings.resultCaution));
    expect(find.byType(ListTile), findsNothing);
    expect(find.text(AppStrings.historyNoMatch), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Pirinç patlağı'), findsOneWidget);

    await _tap(tester, _chip(AppStrings.safeProducts));
    expect(find.text('Sütlü çikolata'), findsOneWidget);
    expect(find.text('Pirinç patlağı'), findsNothing);
  });

  testWidgets('favori yokken filtre nasıl ekleneceğini söyler', (tester) async {
    await _add(_rec('Kraker'));
    await _openHistory(tester);
    await _tap(tester, _chip(AppStrings.safeProducts));
    expect(find.text(AppStrings.noSafeProducts), findsOneWidget);
  });

  testWidgets('basılı tutunca ad düzenlenir', (tester) async {
    await _add(_rec('Kraker'));
    await _openHistory(tester);
    await tester.longPress(find.text('Kraker'));
    await tester.pumpAndSettle();

    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(field).controller!.text, 'Kraker');
    await tester.enterText(field, 'Tuzlu kraker');
    await _tap(tester, find.text(AppStrings.save).last);
    expect(find.text('Tuzlu kraker'), findsOneWidget);
    expect((await _history()).single.productName, 'Tuzlu kraker');
  });

  testWidgets('sonuç sayfasında kalemle ad düzenlenir', (tester) async {
    await _add(_rec('Kraker'));
    await _openHistory(tester);
    await _tap(tester, find.text('Kraker'));
    await _tap(tester, find.byTooltip(AppStrings.editName));
    await tester.enterText(find.byType(TextField), 'Tuzlu kraker');
    await _tap(tester, find.text(AppStrings.save));
    expect(find.text('Tuzlu kraker'), findsOneWidget);
    expect((await _history()).single.productName, 'Tuzlu kraker');
  });

  testWidgets('yeşil sonuç favoriye eklenir ve çıkarılır', (tester) async {
    await _openFresh(tester, _rec('Kraker'));
    await _tap(tester, find.text(AppStrings.addSafeProduct));
    expect((await _history()).single.favorite, isTrue);
    await _tap(tester, find.text(AppStrings.inSafeProducts));
    expect((await _history()).single.favorite, isFalse);
    expect(find.text(AppStrings.addSafeProduct), findsOneWidget);
  });

  testWidgets('yeşil değilse ya da hassasiyet seçilmediyse favori çıkmaz', (
    tester,
  ) async {
    for (final record in [
      _rec('a', status: ResultStatus.caution),
      _rec('b', status: ResultStatus.danger),
      _rec('c', checkedFor: []),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _openFresh(tester, record);
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.text(AppStrings.addSafeProduct), findsNothing);
    }
  });

  testWidgets('K9: profile hassasiyet eklenince eski yeşil uyarılır', (
    tester,
  ) async {
    await _add(_rec('Kraker', favorite: true));
    await _openHistory(tester);
    expect(find.textContaining(AppStrings.scanAgain), findsNothing);

    await _tap(tester, _tab(AppStrings.tabProfile));
    await tapSensitivity(tester, 'Yumurta');
    await _tap(tester, find.text(AppStrings.save));
    await _tap(tester, _tab(AppStrings.tabHistory));

    expect(find.textContaining(AppStrings.scanAgain), findsOneWidget);
    final tile = tester.widget<ListTile>(find.byType(ListTile));
    expect((tile.leading! as Icon).color, AppColors.night.caution);

    await _tap(tester, find.text('Kraker'));
    expect(find.text(AppStrings.staleProfile), findsOneWidget);
    // Kayıtlı sonuç değişmez; favoriden çıkarılabilir.
    expect(find.text(AppStrings.resultSafe), findsOneWidget);
    await scrollToText(tester, AppStrings.inSafeProducts);
    await _tap(tester, find.text(AppStrings.inSafeProducts));
    expect(find.text(AppStrings.addSafeProduct), findsNothing);
  });

  testWidgets('ana sayfadaki son taramada da eski yeşil uyarılır', (
    tester,
  ) async {
    await _add(_rec('Kraker', checkedFor: null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.scanAgain), findsOneWidget);
    expect(find.text(AppStrings.resultSafe), findsNothing);
    await _tap(tester, find.text('Kraker'));
    expect(find.text(AppStrings.staleProfile), findsOneWidget);
  });

  testWidgets('aynı barkod sonra kırmızı çıkarsa favori uyarılır', (
    tester,
  ) async {
    await _add(_rec('Gofret', barcode: '869', favorite: true));
    await _add(
      _rec('Gofret 2', barcode: '869', day: 2, status: ResultStatus.danger),
    );
    await _openHistory(tester);
    await _tap(tester, find.text('Gofret'));
    expect(find.text(AppStrings.staleLaterScan), findsOneWidget);
  });

  testWidgets('profil okunamazsa yeşil kayıt uyarıyla görünür', (tester) async {
    ProfileStore.instance = _BrokenProfileStore();
    await _add(_rec('Kraker'));
    await _openHistory(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Kraker'), findsWidgets);
    expect(find.textContaining(AppStrings.scanAgain), findsOneWidget);
  });

  testWidgets('Tümünü sil favoriyi korur', (tester) async {
    await _add(_rec('Kraker', favorite: true));
    await _add(_rec('Gofret'));
    await _openHistory(tester);
    await _tap(tester, find.text(AppStrings.clearHistory));
    expect(find.text(AppStrings.clearKeepsSafe), findsOneWidget);
    await _tap(tester, find.text(AppStrings.delete));
    expect(find.text('Kraker'), findsOneWidget);
    expect(find.text('Gofret'), findsNothing);
    // Silinecek kayıt kalmadı.
    expect(find.text(AppStrings.clearHistory), findsNothing);
  });

  testWidgets('favori kaydırılınca önce onay sorulur', (tester) async {
    await _add(_rec('Kraker', favorite: true));
    await _openHistory(tester);

    await tester.drag(find.text('Kraker'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.deleteSafeTitle), findsOneWidget);
    await _tap(tester, find.text(AppStrings.cancel));
    expect(find.text('Kraker'), findsOneWidget);
    expect(await _history(), hasLength(1));

    await tester.drag(find.text('Kraker'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await _tap(tester, find.text(AppStrings.delete));
    expect(await _history(), isEmpty);
  });

  testWidgets('yeni sonuç titrer, eski kayıt titremez', (tester) async {
    final haptics = _recordHaptics(tester);
    await _openFresh(tester, _rec('a', status: ResultStatus.danger));
    expect(haptics, ['HapticFeedbackType.heavyImpact']);

    haptics.clear();
    await tester.pumpWidget(const SizedBox());
    await _openHistory(tester);
    await _tap(tester, find.text('a'));
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(haptics, isEmpty);
  });
}
