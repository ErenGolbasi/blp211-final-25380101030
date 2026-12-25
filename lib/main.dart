import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_strings.dart';
import 'app_theme.dart';
import 'firebase_options.dart';
import 'screens/auth_flow.dart';
import 'services/theme_settings.dart';

Future<void> main() async {
  // Firebase başlamadan önce Flutter'ın hazır olması gerekir.
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Uygulama kapanmasın; AuthGate "Tekrar dene" ekranını gösterir.
    if (kDebugMode) debugPrint('Firebase başlatılamadı: $e');
  }
  // Tema ilk kareden önce okunur; yoksa açık tema koyu parlayıp gelirdi.
  await ThemeSettings.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Güneş/ay anahtarı değişince yalnız burası yeniden kurulur, renkler
    // bütün ekranlara temadan yayılır.
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeSettings.light,
      builder: (context, light, home) => MaterialApp(
        // Geliştirme şeridi üst köşedeki Paylaş simgesini örtmesin.
        debugShowCheckedModeBanner: false,
        title: AppStrings.appName,
        // Renkler ve görünüm ayarları lib/app_theme.dart dosyasında.
        theme: light ? AppTheme.day() : AppTheme.night(),
        themeAnimationDuration: const Duration(milliseconds: 350),
        home: home,
      ),
      // Açık oturuma bakar; Giriş ya da ana kabuğu gösterir.
      child: const AuthGate(),
    );
  }
}
