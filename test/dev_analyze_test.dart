// Geliştirme deneme sayfası: metin yapıştır, analiz et, sonucu gör.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/screens/dev_analyze_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';

void main() {
  setUp(() async {
    AuthService.instance = AuthService(InMemoryUserStore());
    ProfileStore.instance = InMemoryProfileStore();
    await AuthService.instance.register('test1', 'Test1234', 'Test1234');
    await AuthService.instance.login('test1', 'Test1234');
    await ProfileStore.instance
        .save(AuthService.instance.currentUser!.id, {'gluten'});
  });

  testWidgets('buğday unu gluten için kırmızı sonuç verir', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const DevAnalyzeScreen()),
    );
    await tester.enterText(
        find.byType(TextField), 'İçindekiler: buğday unu, şeker, tuz.');
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.analyze));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.textContaining('Buğday unu: gluten içerir.'), findsOneWidget);
  });

  testWidgets('içermez beyanı kartın altında görünür', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const DevAnalyzeScreen()),
    );
    await tester.enterText(
        find.byType(TextField), 'İçindekiler: şeker, tuz. Alkol içermez.');
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.analyze));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.resultSafe), findsOneWidget);
    expect(find.text('• Alkol içermez'), findsOneWidget);
  });
}
