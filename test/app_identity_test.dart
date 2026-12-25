// Telefonda görünen ad ve ikon dosyaları (SPEC 1.30).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/app_strings.dart';

void main() {
  test('ad Android ve iPhone tarafında "Okibi"', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:label="${AppStrings.appName}"'));

    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final key in ['CFBundleDisplayName', 'CFBundleName']) {
      final value = RegExp(
        '<key>$key</key>\\s*<string>(.*?)</string>',
      ).firstMatch(plist)![1];
      expect(value, AppStrings.appName, reason: key);
    }
  });

  test('katmanlı ikonun bütün parçaları var', () {
    const res = 'android/app/src/main/res';
    final icon = File(
      '$res/mipmap-anydpi-v26/ic_launcher.xml',
    ).readAsStringSync();
    expect(icon, contains('@drawable/ic_launcher_background'));
    expect(
      File('$res/drawable/ic_launcher_background.xml').existsSync(),
      isTrue,
    );
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      for (final part in ['', '_foreground', '_monochrome']) {
        final file = File('$res/mipmap-$density/ic_launcher$part.png');
        expect(file.existsSync(), isTrue, reason: file.path);
      }
    }
  });
}
