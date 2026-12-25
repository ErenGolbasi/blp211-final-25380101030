import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_strings.dart';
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
    // Güneş/ay anahtarı ya da tema değişince yalnız burası yeniden kurulur, renkler
    // bütün ekranlara temadan yayılır.
    return ListenableBuilder(
      listenable: Listenable.merge([ThemeSettings.light, ThemeSettings.look]),
      builder: (context, home) => MaterialApp(
        // Geliştirme şeridi üst köşedeki Paylaş simgesini örtmesin.
        debugShowCheckedModeBanner: false,
        title: AppStrings.appName,
        // Temalar lib/app_looks.dart, görünüm ayarları app_theme.dart içinde.
        theme: ThemeSettings.look.value.theme(light: ThemeSettings.light.value),
        themeAnimationDuration: const Duration(milliseconds: 350),
        home: home,
      ),
      // Açık oturuma bakar; Giriş ya da ana kabuğu gösterir.
      child: const AuthGate(),
    );
  }
}
