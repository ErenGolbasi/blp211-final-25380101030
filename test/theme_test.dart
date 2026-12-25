// Açık ve koyu tema (SPEC 1.21): renklerin okunurluğu, anahtar ve kayıt.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_looks.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/main.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/theme_settings.dart';
import 'package:okibi/widgets/night_only.dart';
import 'package:okibi/widgets/share_card.dart';
import 'package:okibi/widgets/theme_switch.dart';

import 'helpers.dart';

/// İki rengin karşıtlığı (WCAG); yazı için en az 4,5 gerekir.
double contrast(Color a, Color b) {
  final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
  return x > y ? x / y : y / x;
}

class _BrokenStore implements ThemeStore {
  @override
  Future<bool> loadLight() async => throw StateError('okunamadı');

  @override
  Future<void> saveLight(bool light) async => throw StateError('yazılamadı');

  @override
  Future<String?> loadLook() async => throw StateError('okunamadı');

  @override
  Future<void> saveLook(String name) async => throw StateError('yazılamadı');

  @override
  Future<String?> loadFont() async => throw StateError('okunamadı');

  @override
  Future<void> saveFont(String name) async => throw StateError('yazılamadı');
}

void main() {
  setUp(() {
    ThemeStore.instance = InMemoryThemeStore();
    ThemeSettings.light.value = false;
  });
  tearDown(() => ThemeSettings.light.value = false);

  group('yazılar okunur', () {
    for (final (name, c) in [
      for (final look in appLooks) ...[
        ('${look.name} koyu', look.night),
        ('${look.name} açık', look.day),
      ],
    ]) {
      Color over(Color top) => Color.alphaBlend(top, c.background);

      test('$name temada karşıtlık en az 4,5', () {
        final surfaces = {
          'zemin': c.background,
          'kutu': over(c.glass),
          'pencere': c.card,
          'alt çubuk': over(c.bar),
        };
        final inks = {
          'yazı': c.text,
          'soluk yazı': c.textSoft,
          'vurgu': c.accent,
          'yeşil': c.safe,
          'sarı': c.caution,
          'kırmızı': c.danger,
        };
        for (final surface in surfaces.entries) {
          for (final ink in inks.entries) {
            expect(
              contrast(ink.value, surface.value),
              greaterThanOrEqualTo(4.5),
              reason: '${ink.key} / ${surface.key}',
            );
          }
        }
        // Yazı olmayan nokta ve çubuklar için sınır 3'tür.
        expect(contrast(c.cautionFill, over(c.glass)), greaterThanOrEqualTo(3));
        final pairs = {
          'düğme yazısı': (c.onAccent, c.accent),
          'seçili öğe': (c.text, over(c.selected)),
          'vurgulu kutu': (c.text, over(c.accentSoft)),
          'yeşil kutu': (c.text, over(c.safeBg)),
          'sarı kutu': (c.caution, over(c.cautionBg)),
          'kırmızı kutu': (c.danger, over(c.dangerBg)),
        };
        for (final pair in pairs.entries) {
          expect(
            contrast(pair.value.$1, pair.value.$2),
            greaterThanOrEqualTo(4.5),
            reason: pair.key,
          );
        }
      });

      test('$name temada hareketli ışıkların üstünde de okunur', () {
        for (final light in c.lights) {
          // Işığın en parlak yeri ortasıdır.
          // Koyu temada renkli yazılar ışığın ortasına gelince iri puntodadır.
          for (final ink in [
            c.text,
            if (c.brightness == Brightness.light) ...[
              c.textSoft,
              c.accent,
              c.safe,
              c.caution,
              c.danger,
            ],
          ]) {
            expect(contrast(ink, over(light)), greaterThanOrEqualTo(4.5));
          }
        }
      });
    }
  });

  group('ThemeSettings', () {
    test('ilk açılışta koyudur, seçim hatırlanır', () async {
      await ThemeSettings.load();
      expect(ThemeSettings.light.value, isFalse);
      await ThemeSettings.toggle();
      ThemeSettings.light.value = false; // uygulama kapandı
      await ThemeSettings.load();
      expect(ThemeSettings.light.value, isTrue);
    });

    test('ayar okunamaz ya da yazılamazsa uygulama yine çalışır', () async {
      ThemeStore.instance = _BrokenStore();
      await ThemeSettings.load();
      expect(ThemeSettings.light.value, isFalse);
      await ThemeSettings.toggle();
      expect(ThemeSettings.light.value, isTrue);
    });
  });

  group('ekranlar', () {
    setUp(() async {
      ProfileStore.instance = InMemoryProfileStore();
      HistoryStore.instance = InMemoryHistoryStore();
      AuthService.instance = newAuthService();
    });

    AppColors colorsAt(WidgetTester tester, Type type) =>
        tester.element(find.byType(type).first).colors;

    testWidgets('anahtar bütün uygulamayı değiştirir ve geri döner', (
      tester,
    ) async {
      await signIn('test1');
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(colorsAt(tester, MainShell), AppColors.night);

      await tester.tap(find.byType(ThemeSwitch));
      await tester.pumpAndSettle();
      expect(colorsAt(tester, MainShell), AppColors.day);
      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.light,
      );
      expect(await ThemeStore.instance.loadLight(), isTrue);

      await tester.tap(find.byType(ThemeSwitch));
      await tester.pumpAndSettle();
      expect(colorsAt(tester, MainShell), AppColors.night);
    });

    testWidgets('anahtar yalnız Ana sayfada, sağ üsttedir', (tester) async {
      await signIn('test1');
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final center = tester.getCenter(find.byType(ThemeSwitch));
      final screen = tester.getSize(find.byType(MainShell));
      expect(center.dx, greaterThan(screen.width / 2));
      expect(center.dy, lessThan(kToolbarHeight));

      await tester.tap(find.text(AppStrings.tabHistory));
      await tester.pumpAndSettle();
      expect(find.byType(ThemeSwitch), findsNothing);
    });

    testWidgets('ekran okuyucu anahtarın durumunu söyler', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.night(),
          home: const Scaffold(body: Center(child: ThemeSwitch())),
        ),
      );
      expect(
        tester.getSemantics(find.byType(ThemeSwitch)),
        matchesSemantics(
          label: AppStrings.lightTheme,
          hasToggledState: true,
          isToggled: false,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      expect(
        tester.getSize(find.byType(ThemeSwitch)).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('kamera ekranları açık temada da koyu kalır', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.day(),
          home: const NightOnly(child: Text('kamera')),
        ),
      );
      final inside = tester.element(find.text('kamera'));
      expect(inside.colors, AppColors.night);
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(
          of: find.byType(NightOnly),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
      );
      expect(region.value, SystemUiOverlayStyle.light);
    });

    testWidgets('paylaşılan kart açık temada da koyudur', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.day(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ShareCard(
                record: ScanRecord(
                  createdAt: DateTime(2026),
                  source: ScanSource.label,
                  status: ResultStatus.danger,
                  reasons: const ['Buğday unu: gluten içerir.'],
                ),
              ),
            ),
          ),
        ),
      );
      final title = tester.widget<Text>(find.text(AppStrings.shareDanger));
      expect(title.style!.color, AppColors.night.danger);
      final reason = tester.widget<Text>(
        find.text('Buğday unu: gluten içerir.'),
      );
      expect(reason.style!.color, AppColors.night.text);
    });
  });
}
