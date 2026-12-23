// Geçmiş sekmesi: liste, sonucu yeniden açma (K6) ve silme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';

// Kamera ve OCR yerine sabit metin döndüren sahte okuyucu.
class _FakeReader implements LabelReader {
  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) async =>
      const LabelPhoto(['x.jpg']);

  @override
  Future<List<String>> readTexts(LabelPhoto photo) async => [
    'İçindekiler: buğday unu, şeker',
  ];
}

// Okuma hep hata verir.
class _BrokenListStore extends InMemoryHistoryStore {
  @override
  Future<List<ScanRecord>> list(int userId) async =>
      throw Exception('veritabanı');
}

// İlk okumalar çalışır; fail açılınca okuma hata verir.
class _FailingReloadStore extends InMemoryHistoryStore {
  bool fail = false;

  @override
  Future<List<ScanRecord>> list(int userId) =>
      fail ? Future.error(Exception('veritabanı')) : super.list(userId);
}

// Silme ve tümünü silme hep hata verir.
class _BrokenDeleteStore extends InMemoryHistoryStore {
  @override
  Future<void> delete(int userId, int id) async =>
      throw Exception('veritabanı');

  @override
  Future<void> clear(int userId) async => throw Exception('veritabanı');
}

final _label = ScanRecord(
  createdAt: DateTime(2026, 12, 22, 9, 5),
  source: ScanSource.label,
  status: ResultStatus.safe,
  reasons: const [],
);

final _barcode = ScanRecord(
  createdAt: DateTime(2026, 12, 23, 14, 10),
  source: ScanSource.barcode,
  productName: 'Deneme Bisküvi',
  status: ResultStatus.danger,
  reasons: const ['Buğday unu: gluten içerir.'],
  claims: const ['domuz'],
  footnotes: const [AppStrings.offSource, AppStrings.offVolunteers],
);

int get _userId => AuthService.instance.currentUser!.id;

Future<List<ScanRecord>> _history() => HistoryStore.instance.list(_userId);

Future<void> _add(ScanRecord record) =>
    HistoryStore.instance.add(_userId, record);

// Kabuğu (yeniden) açar ve Geçmiş sekmesine geçer.
Future<void> _openHistory(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox()); // önceki kabuk tamamen kapanır
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.night(), home: const MainShell()),
  );
  await _goHistory(tester);
}

Future<void> _goHistory(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(AppStrings.tabHistory),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _swipe(WidgetTester tester, String title) async {
  await tester.drag(find.text(title), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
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

  test('dateTime Türkçe ay adıyla ve iki haneli saatle yazar', () {
    expect(
      AppStrings.dateTime(DateTime(2026, 12, 23, 14, 10)),
      '23 Aralık 2026, 14:10',
    );
    expect(
      AppStrings.dateTime(DateTime(2027, 1, 5, 9, 7)),
      '5 Ocak 2027, 09:07',
    );
  });

  testWidgets('kayıt yoksa boş yazısı görünür', (tester) async {
    await _openHistory(tester);

    expect(find.text(AppStrings.historyEmpty), findsOneWidget);
    expect(find.text(AppStrings.clearHistory), findsNothing);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('satırlar: en yeni üstte, ad, tarih, renk ve simge', (
    tester,
  ) async {
    await _add(_label);
    await _add(_barcode);
    await _openHistory(tester);

    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect(tiles, hasLength(2));
    expect((tiles[0].title! as Text).data, 'Deneme Bisküvi');
    expect((tiles[0].subtitle! as Text).data, '23 Aralık 2026, 14:10');
    expect((tiles[0].leading! as Icon).color, AppColors.danger);
    expect((tiles[0].trailing! as Icon).icon, Icons.qr_code);
    expect((tiles[1].title! as Text).data, AppStrings.labelPhoto);
    expect((tiles[1].subtitle! as Text).data, '22 Aralık 2026, 09:05');
    expect((tiles[1].leading! as Icon).color, AppColors.safe);
    expect((tiles[1].trailing! as Icon).icon, Icons.document_scanner_outlined);
  });

  testWidgets('K6: taranan sonuç listede durur ve aynen açılır', (
    tester,
  ) async {
    LabelReader.instance = _FakeReader();
    await ProfileStore.instance.save(_userId, {'gluten'});
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.scanLabel));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    await _tapText(tester, AppStrings.skip); // ürün adı penceresi
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Kabuk yeniden açılınca kayıt durur.
    await _openHistory(tester);
    await _tapText(tester, AppStrings.labelPhoto);

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
  });

  testWidgets('barkod kaydı ürün adı, beyan ve alt notlarla açılır', (
    tester,
  ) async {
    await _add(_barcode);
    await _openHistory(tester);
    await _tapText(tester, 'Deneme Bisküvi');

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
    expect(find.text('• Domuz içermez'), findsOneWidget);
    expect(find.text(AppStrings.offSource), findsOneWidget);
    expect(find.text(AppStrings.offVolunteers), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
  });

  testWidgets('başka hesap bu geçmişi görmez', (tester) async {
    await _add(_barcode);
    await AuthService.instance.logout();
    await AuthService.instance.register('test2', 'Test1234', 'Test1234');
    await AuthService.instance.login('test2', 'Test1234');
    await _openHistory(tester);

    expect(find.text(AppStrings.historyEmpty), findsOneWidget);
    expect(find.text('Deneme Bisküvi'), findsNothing);
  });

  testWidgets('yana kaydırılan kayıt silinir', (tester) async {
    await _add(_label);
    await _add(_barcode);
    await _openHistory(tester);
    await _swipe(tester, 'Deneme Bisküvi');

    expect(tester.takeException(), isNull);
    expect(find.text('Deneme Bisküvi'), findsNothing);
    expect(find.text(AppStrings.labelPhoto), findsOneWidget);
    expect((await _history()).single.source, ScanSource.label);
  });

  testWidgets('Tümünü sil: Vazgeç korur, Sil boşaltır', (tester) async {
    await _add(_label);
    await _add(_barcode);
    await _openHistory(tester);

    await _tapText(tester, AppStrings.clearHistory);
    expect(find.text(AppStrings.clearHistoryTitle), findsOneWidget);
    expect(find.text(AppStrings.clearHistoryBody), findsOneWidget);
    await _tapText(tester, AppStrings.cancel);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(await _history(), hasLength(2));

    await _tapText(tester, AppStrings.clearHistory);
    await _tapText(tester, AppStrings.delete);
    expect(find.text(AppStrings.historyEmpty), findsOneWidget);
    expect(await _history(), isEmpty);
  });

  testWidgets('açık sekme yeni kayıtla yenilenir', (tester) async {
    await _openHistory(tester);
    expect(find.text(AppStrings.historyEmpty), findsOneWidget);

    await _add(_barcode);
    await tester.pumpAndSettle();

    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.historyEmpty), findsNothing);
  });

  testWidgets('geçmiş okunamazsa hata yazısı görünür', (tester) async {
    HistoryStore.instance = _BrokenListStore();
    await _openHistory(tester);

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
  });

  testWidgets('adı olmayan barkod kaydı "Barkodlu ürün" diye listelenir', (
    tester,
  ) async {
    await _add(_label);
    await _add(
      ScanRecord(
        createdAt: DateTime(2026, 12, 23, 15),
        source: ScanSource.barcode,
        status: ResultStatus.caution,
        reasons: const [],
      ),
    );
    await _openHistory(tester);

    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles[0].title! as Text).data, 'Barkodlu ürün');
    expect((tiles[1].title! as Text).data, AppStrings.labelPhoto);
  });

  testWidgets('yenileme hata verirse yüklü liste kalır ve uyarı çıkar', (
    tester,
  ) async {
    final store = _FailingReloadStore();
    HistoryStore.instance = store;
    await _add(_barcode);
    await _openHistory(tester);

    store.fail = true;
    await _add(_label); // değişiklik bildirimi yeniden okutur
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
  });

  testWidgets('silinemeyen kayıt geri gelir ve uyarı çıkar', (tester) async {
    HistoryStore.instance = _BrokenDeleteStore();
    await _add(_barcode);
    await _openHistory(tester);
    await _swipe(tester, 'Deneme Bisküvi');

    expect(tester.takeException(), isNull);
    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
  });

  testWidgets('tümü silinemezse liste kalır ve uyarı çıkar', (tester) async {
    HistoryStore.instance = _BrokenDeleteStore();
    await _add(_barcode);
    await _openHistory(tester);
    await _tapText(tester, AppStrings.clearHistory);
    await _tapText(tester, AppStrings.delete);

    expect(tester.takeException(), isNull);
    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
  });
}
