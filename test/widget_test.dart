import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/main.dart';

void main() {
  // Geçici duman testi: uygulama açılıyor ve tema demosu görünüyor mu?
  testWidgets('Uygulama tema demosuyla açılır', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Okibi · Tema demosu'), findsOneWidget);
    expect(find.text('Giriş yap'), findsOneWidget);
  });
}
