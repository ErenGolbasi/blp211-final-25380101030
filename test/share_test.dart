// Paylaşma (SPEC 1.19): hangi sonuç paylaşılır, kartta ne yazar, ne gönderilir.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/record_check.dart';
import 'package:okibi/services/result_sharer.dart';
import 'package:okibi/widgets/share_card.dart';

class FakeSharer implements ResultSharer {
  final List<({Uint8List png, String text})> sent = [];
  bool fails = false;

  @override
  Future<void> share(Uint8List png, String text) async {
    if (fails) throw StateError('paylaşılamadı');
    sent.add((png: png, text: text));
  }
}

ScanRecord record({
  ResultStatus status = ResultStatus.danger,
  String? name = 'Bisküvi',
  List<String> reasons = const ['Buğday unu: gluten içerir.'],
  List<String> footnotes = const [],
  List<String>? checkedFor = const ['gluten'],
}) => ScanRecord(
  createdAt: DateTime(2026, 12, 24),
  source: ScanSource.barcode,
  productName: name,
  status: status,
  reasons: reasons,
  footnotes: footnotes,
  checkedFor: checkedFor,
);

void main() {
  late FakeSharer sharer;

  setUp(() => ResultSharer.instance = sharer = FakeSharer());

  group('canShare', () {
    test('kırmızı, sarı ve güncel yeşil paylaşılır', () {
      for (final status in ResultStatus.values) {
        expect(canShare(record(status: status), null), isTrue);
      }
    });

    test('güncelliğini yitirmiş yeşil paylaşılmaz', () {
      for (final reason in StaleReason.values) {
        expect(canShare(record(status: ResultStatus.safe), reason), isFalse);
      }
    });

    test('hiç hassasiyet seçilmeden çıkan sonuç paylaşılmaz', () {
      for (final status in ResultStatus.values) {
        expect(
          canShare(record(status: status, checkedFor: const []), null),
          isFalse,
        );
      }
    });

    test('eski kayıtta seçim bilinmez: yalnız uyarılar paylaşılır', () {
      bool shareable(ResultStatus status) =>
          canShare(record(status: status, checkedFor: null), null);
      expect(shareable(ResultStatus.safe), isFalse);
      expect(shareable(ResultStatus.caution), isTrue);
      expect(shareable(ResultStatus.danger), isTrue);
    });
  });

  group('ShareCard', () {
    Future<void> pump(WidgetTester tester, ScanRecord record) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.night(),
            home: Scaffold(
              body: SingleChildScrollView(child: ShareCard(record: record)),
            ),
          ),
        );

    testWidgets('ürünü anlatır, "size uygun değil" demez', (tester) async {
      await pump(tester, record(footnotes: const [AppStrings.offSource]));
      expect(find.text('Bisküvi'), findsOneWidget);
      expect(find.text(AppStrings.shareDanger), findsOneWidget);
      expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
      expect(find.text(AppStrings.offSource), findsOneWidget);
      expect(find.text(AppStrings.shareNote), findsOneWidget);
      expect(find.text(AppStrings.shareCheck), findsOneWidget);
      expect(find.textContaining(AppStrings.resultDanger), findsNothing);
    });

    testWidgets('yeşilde bulgu yok der, "seçtiğiniz" demez', (tester) async {
      await pump(
        tester,
        record(status: ResultStatus.safe, reasons: const [], name: null),
      );
      expect(find.text(AppStrings.shareSafe), findsOneWidget);
      expect(find.text(AppStrings.noRiskFound), findsNothing);
    });

    testWidgets('altıdan çok neden kısaltılır', (tester) async {
      await pump(
        tester,
        record(reasons: [for (var i = 1; i <= 9; i++) 'Madde $i']),
      );
      expect(find.text('Madde 6'), findsOneWidget);
      expect(find.text('Madde 7'), findsNothing);
      expect(find.text(AppStrings.shareMore(3)), findsOneWidget);
    });

    testWidgets('kendi yasaklı maddesi karşıdakine göre yazılır', (
      tester,
    ) async {
      await pump(
        tester,
        record(reasons: const ['Tarçın: yasaklı listenizde.']),
      );
      expect(find.text('Tarçın: istenmeyen madde.'), findsOneWidget);
    });
  });

  group('Sonuç ekranı', () {
    Future<void> open(WidgetTester tester, Widget screen) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.night(), home: screen),
      );
      await tester.pumpAndSettle();
    }

    // Resme çevirme gerçek zaman ister.
    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.byTooltip(AppStrings.share));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.sharePrivacy), findsOneWidget);
      expect(sharer.sent, isEmpty);
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, AppStrings.share));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();
    }

    testWidgets('önizlemeden sonra kart ve yazı gönderilir', (tester) async {
      await open(tester, ResultScreen.record(record()));
      await send(tester);
      final sent = sharer.sent.single;
      expect(sent.png.sublist(1, 4), 'PNG'.codeUnits);
      expect(sent.text, contains('Bisküvi'));
      expect(sent.text, contains(AppStrings.shareDanger));
      expect(find.byType(ShareCard), findsNothing); // pencere kapandı
    });

    testWidgets('paylaşılamazsa uyarı çıkar, sonuç yerinde kalır', (
      tester,
    ) async {
      sharer.fails = true;
      await open(tester, ResultScreen.record(record()));
      await send(tester);
      expect(find.text(AppStrings.shareFailed), findsOneWidget);
      expect(find.text(AppStrings.resultDanger), findsOneWidget);
    });

    testWidgets('eski yeşil sonuçta Paylaş yok', (tester) async {
      await open(
        tester,
        ResultScreen.record(
          record(status: ResultStatus.safe, reasons: const []),
          stale: StaleReason.profileChanged,
        ),
      );
      expect(find.byTooltip(AppStrings.share), findsNothing);
    });
  });
}
