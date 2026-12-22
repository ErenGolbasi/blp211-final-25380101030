import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/result_text.dart';
import 'package:okibi/widgets/result_card.dart' show ResultCard;

void main() {
  final dict = Dictionary.parse(
    File('assets/dictionary/tr.json').readAsStringSync(),
  );

  AnalysisResult make(
    ResultStatus status, {
    List<Finding> findings = const [],
    bool unreadable = false,
    bool noSens = false,
    List<String> freeClaims = const [],
  }) => AnalysisResult(
    status: status,
    findings: findings,
    unreadable: unreadable,
    noSensitivitiesSelected: noSens,
    freeClaims: freeClaims,
  );

  const wheat = Finding('gluten', FindingKind.definite, 'buğday unu');

  group('reasonLines', () {
    test('danger bulgusu', () {
      final res = make(ResultStatus.danger, findings: [wheat]);
      expect(reasonLines(res, dict), ['Buğday unu: gluten içerir.']);
    });
    test('okunamadı', () {
      final res = make(ResultStatus.caution, unreadable: true);
      expect(reasonLines(res, dict), [AppStrings.unreadableText]);
    });
    test('hassasiyet seçilmedi', () {
      final res = make(ResultStatus.safe, noSens: true);
      expect(reasonLines(res, dict), [AppStrings.noSensitivitiesSelected]);
    });
    test('okunamadı ve hassasiyet seçilmedi', () {
      final res = make(ResultStatus.caution, unreadable: true, noSens: true);
      expect(reasonLines(res, dict), [
        AppStrings.unreadableText,
        AppStrings.noSensitivitiesSelected,
      ]);
    });
    test('okunamadı ve bulgu', () {
      final res = make(
        ResultStatus.danger,
        unreadable: true,
        findings: [wheat],
      );
      expect(reasonLines(res, dict), [
        AppStrings.unreadableText,
        'Buğday unu: gluten içerir.',
      ]);
    });
    test('güvenli ve bulgu yok', () {
      expect(reasonLines(make(ResultStatus.safe), dict), isEmpty);
    });
  });

  test('statusTitle', () {
    expect(statusTitle(ResultStatus.safe), AppStrings.resultSafe);
    expect(statusTitle(ResultStatus.caution), AppStrings.resultCaution);
    expect(statusTitle(ResultStatus.danger), AppStrings.resultDanger);
  });

  test('freeClaim ilk harfi Türkçe kurala göre büyütür', () {
    expect(AppStrings.freeClaim('irmik'), 'İrmik içermez');
  });

  group('ResultScreen', () {
    testWidgets('gerçek sonuç', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: make(ResultStatus.danger, findings: [wheat]),
            reasons: const ['Buğday unu: gluten içerir.'],
          ),
        ),
      );
      expect(find.text(AppStrings.resultDanger), findsOneWidget);
      expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
      expect(find.text(AppStrings.checkPackage), findsOneWidget);
      expect(find.text(AppStrings.sample), findsNothing);
    });
    testWidgets('örnek etiketi', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: make(ResultStatus.danger, findings: [wheat]),
            reasons: const ['x'],
            isSample: true,
          ),
        ),
      );
      expect(find.text(AppStrings.sample), findsOneWidget);
    });
    testWidgets('neden yoksa risk bulunamadı', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: make(ResultStatus.safe),
            reasons: const [],
          ),
        ),
      );
      expect(find.text(AppStrings.noRiskFound), findsOneWidget);
    });
    testWidgets('içermez beyanları listelenir', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: make(ResultStatus.safe, freeClaims: ['domuz', 'alkol']),
            reasons: const [],
          ),
        ),
      );
      expect(find.text('Etikete göre içermiyor'), findsOneWidget);
      expect(find.text('• Domuz içermez'), findsOneWidget);
      expect(find.text('• Alkol içermez'), findsOneWidget);
      // Liste, sonuç kartı ile "kendiniz de kontrol edin" uyarısı arasında.
      final claimsTop = tester.getTopLeft(find.text('• Domuz içermez')).dy;
      expect(
        claimsTop,
        greaterThan(tester.getBottomLeft(find.byType(ResultCard)).dy),
      );
      expect(
        claimsTop,
        lessThan(tester.getTopLeft(find.text(AppStrings.checkPackage)).dy),
      );
    });
    testWidgets('beyan yoksa başlık görünmez', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: make(ResultStatus.safe),
            reasons: const [],
          ),
        ),
      );
      expect(find.text('Etikete göre içermiyor'), findsNothing);
    });
  });
}
