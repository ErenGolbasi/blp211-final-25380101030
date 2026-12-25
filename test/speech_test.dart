// Sesli okuma (SPEC 1.18): hangi cümleler okunur, ses listesi, düğme ve ayarlar.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/screens/speech_screen.dart';
import 'package:okibi/services/record_check.dart';
import 'package:okibi/services/result_text.dart';
import 'package:okibi/services/speech_player.dart';
import 'package:okibi/services/speech_script.dart';
import 'package:okibi/services/speech_settings.dart';
import 'package:okibi/services/voice_catalog.dart';
import 'package:okibi/widgets/speech_button.dart';
import 'package:okibi/widgets/voice_avatar.dart';

import 'fake_speech.dart';

AnalysisResult result(
  ResultStatus status, [
  List<Finding> findings = const [],
  bool noSelection = false,
]) => AnalysisResult(
  status: status,
  findings: findings,
  unreadable: false,
  noSensitivitiesSelected: noSelection,
);

ScanRecord record({
  ResultStatus status = ResultStatus.danger,
  List<String>? speech,
}) => ScanRecord(
  createdAt: DateTime(2026, 12, 23),
  source: ScanSource.label,
  productName: 'Bisküvi',
  status: status,
  reasons: const ['Buğday unu: gluten içerir.'],
  speech: speech,
);

void main() {
  late FakeSpeechPlayer player;

  setUp(() {
    player = FakeSpeechPlayer();
    SpeechPlayer.instance = player;
    SpeechSettingsStore.instance = InMemorySpeechSettingsStore();
  });

  group('speechLines', () {
    test('kesin bulgu: durum ve hassasiyet, her biri bir kez', () {
      expect(
        speechLines(
          result(ResultStatus.danger, const [
            Finding('gluten', FindingKind.definite, 'buğday unu'),
            Finding('gluten', FindingKind.definite, 'irmik'),
          ]),
        ),
        ['status.danger', 'found.gluten'],
      );
    });

    test('kesin olan önce okunur, aynı hassasiyetin izi ayrıca okunmaz', () {
      expect(
        speechLines(
          result(ResultStatus.danger, const [
            Finding('milk', FindingKind.trace, 'süt'),
            Finding('egg', FindingKind.trace, 'yumurta'),
            Finding('milk', FindingKind.definite, 'süt tozu'),
          ]),
        ),
        ['status.danger', 'found.milk', 'trace.egg'],
      );
    });

    test('kullanıcının kendi maddesinin adı söylenmez', () {
      expect(
        speechLines(
          result(ResultStatus.danger, const [
            Finding('own:tarçın', FindingKind.definite, 'tarçın'),
            Finding('own:nane', FindingKind.definite, 'nane'),
          ]),
        ),
        ['status.danger', 'found.own'],
      );
    });

    test('yeşil: eşleşme yok ya da hassasiyet seçilmemiş', () {
      expect(speechLines(result(ResultStatus.safe)), ['status.safe', 'none']);
      expect(speechLines(result(ResultStatus.safe, const [], true)), [
        'status.safe',
        'no_selection',
      ]);
    });

    test('okuma notları bulgudan önce gelir, "eşleşme yok" denmez', () {
      const unread = AnalysisResult(
        status: ResultStatus.caution,
        findings: [],
        unreadable: true,
        noSensitivitiesSelected: false,
        unverified: true,
      );
      expect(speechLines(unread, incomplete: true), [
        'status.caution',
        'note.unreadable',
        'note.unverified',
        'note.incomplete',
      ]);
    });
  });

  group('recordSpeech', () {
    test('ambalaj uyarısı hep sondadır', () {
      expect(
        recordSpeech(ResultStatus.danger, ['status.danger', 'found.gluten']),
        ['status.danger', 'found.gluten', 'check_package'],
      );
    });
    test('güncelliğini yitiren sonuçta önce uyarı', () {
      expect(
        recordSpeech(ResultStatus.safe, ['status.safe', 'none'], stale: true),
        ['stale', 'status.safe', 'none', 'check_package'],
      );
    });
    test('1.18 öncesi kayıt ayrıntıyı ekrana bırakır', () {
      expect(recordSpeech(ResultStatus.caution, null), [
        'status.caution',
        'details_on_screen',
        'check_package',
      ]);
    });
  });

  test('kayıt cümleleri saklar; eski kayıtta null', () {
    final map = record(speech: ['status.danger']).toMap();
    expect(ScanRecord.fromMap('1', map)!.speech, ['status.danger']);
    map.remove('speech');
    expect(ScanRecord.fromMap('1', map)!.speech, isNull);
    expect(record(speech: ['a']).copyWith(favorite: true).speech, ['a']);
  });

  group('ses listesi', () {
    final catalog = VoiceCatalog.parse(
      File('assets/voices/voices.json').readAsStringSync(),
    );

    test('üç dilde birer ücretsiz kadın ve erkek, kilitli Robot ve Peri', () {
      expect(catalog.voices, hasLength(12));
      for (final language in ['tr', 'en', 'de']) {
        final voices = catalog.voices.where((v) => v.language == language);
        expect(
          voices.where((v) => !v.locked).map((v) => v.female),
          unorderedEquals([true, false]),
        );
        expect(voices.where((v) => v.locked).map((v) => v.id), [
          '${language}_robot',
          '${language}_peri',
        ]);
      }
      // Kilitli bir ses hiçbir zaman yedek ses olmaz.
      expect(catalog.voices.first.locked, isFalse);
      for (final voice in catalog.voices) {
        expect(voice.item.id, matches(RegExp(r'^voice:[a-z_]+$')));
        expect(voice.item.price, 300);
      }
    });

    test('her sesin her cümlesinin dosyası var ve pubspec onu paketliyor', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final voice in catalog.voices) {
        expect(pubspec, contains('- assets/voices/${voice.id}/'));
        for (final line in catalog.lines) {
          final file = File('assets/voices/${voice.id}/$line.m4a');
          expect(file.existsSync(), isTrue, reason: file.path);
        }
        for (final portrait in [voice.portrait, voice.talkingPortrait]) {
          expect(File(portrait).existsSync(), isTrue, reason: portrait);
        }
        expect(voice.about, isNotEmpty);
      }
    });

    test('sözlüğün verebileceği her bulgunun cümlesi var', () {
      final dictionary = Dictionary.parse(
        File('assets/dictionary/tr.json').readAsStringSync(),
      );
      final expected = {
        for (final status in ResultStatus.values) 'status.${status.name}',
        'none', 'no_selection', 'stale', 'details_on_screen', 'check_package',
        'note.unreadable', 'note.unverified', 'note.incomplete', 'sample',
        for (final id in [
          for (final rule in dictionary.sensitivities) rule.id,
          'own',
        ])
          for (final kind in ['found', 'trace', 'unclear']) '$kind.$id',
        for (final rule in dictionary.sensitivities)
          if (rule.suspicious.isNotEmpty) 'suspicious.${rule.id}',
        'suspicious.lactose_intolerance',
      };
      expect(expected.difference(catalog.lines), isEmpty);
    });

    test('bilinmeyen cümle atlanmaz, ekrana yönlendirir', () {
      final voice = catalog.voices.first;
      expect(
        catalog.assets(voice, ['status.danger', 'found.yeni', 'trace.yeni']),
        [
          'assets/voices/${voice.id}/status.danger.m4a',
          'assets/voices/${voice.id}/details_on_screen.m4a',
        ],
      );
    });

    test('kayıtlı ses artık yoksa ilk ses kullanılır', () {
      expect(catalog.voice('silinmis').id, catalog.voices.first.id);
      expect(catalog.voice('tr_kaan').name, 'Kaan');
    });
  });

  group('Sonuç ekranı', () {
    Future<void> open(WidgetTester tester, Widget screen) async {
      await tester.runAsync(VoiceCatalog.load);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.night(), home: screen),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('"Sesli oku" seçilen sesle okur, "Durdur" keser', (
      tester,
    ) async {
      await SpeechSettingsStore.instance.save(
        const SpeechSettings(voiceId: 'tr_kaan'),
      );
      await open(
        tester,
        ResultScreen.record(record(speech: ['status.danger', 'found.gluten'])),
      );
      expect(player.played, isEmpty);
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      expect(player.played.single, [
        'assets/voices/tr_kaan/status.danger.m4a',
        'assets/voices/tr_kaan/found.gluten.m4a',
        'assets/voices/tr_kaan/check_package.m4a',
      ]);
      // Okuyan kişinin portresi düğmede konuşur.
      final avatar = tester.widget<VoiceAvatar>(find.byType(VoiceAvatar));
      expect(avatar.voice.id, 'tr_kaan');
      expect(avatar.talking, isTrue);
      await tester.tap(find.text(AppStrings.stopReading));
      await tester.pumpAndSettle();
      expect(player.stops, 1);
      expect(find.text(AppStrings.readAloud), findsOneWidget);
    });

    for (final status in ResultStatus.values) {
      testWidgets('düğme başlıkla nedenler arasında durur (${status.name})', (
        tester,
      ) async {
        await open(
          tester,
          ResultScreen(result: result(status), reasons: const ['Neden']),
        );
        final button = tester.getRect(find.byType(SpeechButton));
        final title = tester.getRect(find.text(statusTitle(status)));
        final reason = tester.getRect(find.text('Neden'));
        expect(button.top, greaterThanOrEqualTo(title.bottom));
        expect(button.bottom, lessThanOrEqualTo(reason.top));
      });
    }

    testWidgets('okuma bitince düğme eski hâline döner', (tester) async {
      await open(tester, ResultScreen.record(record()));
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      player.finish();
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.readAloud), findsOneWidget);
    });

    testWidgets('güncel olmayan kayıtta önce uyarı okunur', (tester) async {
      await open(
        tester,
        ResultScreen.record(
          record(status: ResultStatus.safe, speech: ['status.safe', 'none']),
          stale: StaleReason.profileChanged,
        ),
      );
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      expect(player.played.single.first, endsWith('/stale.m4a'));
    });

    testWidgets('sayfadan çıkınca ses kesilir', (tester) async {
      await open(tester, ResultScreen.record(record()));
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      expect(player.stops, 1);
    });

    testWidgets('uygulama arka plana geçince ses kesilir', (tester) async {
      await open(tester, ResultScreen.record(record()));
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(player.stops, 1);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.readAloud), findsOneWidget);
    });

    testWidgets('çalınamazsa uyarı çıkar, sonuç yerinde kalır', (tester) async {
      player.fail = true;
      await open(tester, ResultScreen.record(record()));
      await tester.tap(find.text(AppStrings.readAloud));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.readAloudFailed), findsOneWidget);
      expect(find.text(AppStrings.resultDanger), findsOneWidget);
      expect(find.text(AppStrings.readAloud), findsOneWidget);
    });

    group('otomatik okuma', () {
      ResultScreen fresh() => ResultScreen(
        result: result(ResultStatus.danger),
        reasons: const [],
        record: record(speech: ['status.danger']),
      );

      testWidgets('kapalıyken yeni sonuç okunmaz', (tester) async {
        await open(tester, fresh());
        expect(player.played, isEmpty);
      });
      testWidgets('açıkken yeni sonuç kendiliğinden okunur', (tester) async {
        await SpeechSettingsStore.instance.save(
          const SpeechSettings(autoRead: true),
        );
        await open(tester, fresh());
        expect(player.played, hasLength(1));
        expect(find.text(AppStrings.stopReading), findsOneWidget);
      });
      testWidgets('açıkken geçmişten açılan kayıt okunmaz', (tester) async {
        await SpeechSettingsStore.instance.save(
          const SpeechSettings(autoRead: true),
        );
        await open(tester, ResultScreen.record(record()));
        expect(player.played, isEmpty);
      });
    });
  });

  group('Sesli okuma ekranı', () {
    Future<void> open(WidgetTester tester) async {
      await tester.runAsync(VoiceCatalog.load);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.night(), home: const SpeechScreen()),
      );
      await tester.pumpAndSettle();
    }

    VoiceAvatar avatar(WidgetTester tester, String name) =>
        tester.widget<VoiceAvatar>(
          find.byWidgetPredicate(
            (w) => w is VoiceAvatar && w.voice.name == name,
          ),
        );

    testWidgets('dokunulan kişi seçilir, kaydedilir ve kendini tanıtır', (
      tester,
    ) async {
      await open(tester);
      expect(avatar(tester, 'Ada').selected, isTrue); // ilk ses
      await tester.tap(find.text('Kaan'));
      await tester.pumpAndSettle();
      expect(player.played.single, ['assets/voices/tr_kaan/sample.m4a']);
      expect(avatar(tester, 'Kaan').talking, isTrue);
      expect(avatar(tester, 'Kaan').selected, isTrue);
      expect(avatar(tester, 'Ada').selected, isFalse);
      player.finish();
      await tester.pumpAndSettle();
      expect(avatar(tester, 'Kaan').talking, isFalse);
      // Yeniden açılınca seçim durur.
      await open(tester);
      expect(avatar(tester, 'Kaan').selected, isTrue);
    });

    testWidgets('konuşana yeniden dokununca susar', (tester) async {
      await open(tester);
      await tester.tap(find.text('Kaan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaan'));
      await tester.pumpAndSettle();
      expect(player.played, hasLength(1));
      expect(player.stops, 1);
      expect(avatar(tester, 'Kaan').talking, isFalse);
      expect(avatar(tester, 'Kaan').selected, isTrue);
    });

    testWidgets('konuşma sürerken başkasına dokununca o konuşur', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Kaan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ada'));
      await tester.pumpAndSettle();
      expect(avatar(tester, 'Kaan').talking, isFalse);
      expect(avatar(tester, 'Ada').talking, isTrue);
    });

    testWidgets('otomatik okuma hemen kaydedilir', (tester) async {
      await open(tester);
      await tester.tap(find.text(AppStrings.autoRead));
      await tester.pumpAndSettle();
      expect((await SpeechSettingsStore.instance.load()).autoRead, isTrue);
    });

    testWidgets('altı kişi dillerine göre görünür, gerçek olmadıkları yazar', (
      tester,
    ) async {
      await open(tester);
      for (final name in ['Ada', 'Kaan', 'Emma', 'George', 'Lena', 'Jonas']) {
        await tester.scrollUntilVisible(find.text(name), 100);
      }
      await tester.scrollUntilVisible(find.text(AppStrings.voiceAiNote), 100);
    });
  });
}
