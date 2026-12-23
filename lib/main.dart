import 'package:flutter/material.dart';

import 'app_strings.dart';
import 'app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  // Veritabanı okunmadan önce Flutter'ın hazır olması gerekir.
  WidgetsFlutterBinding.ensureInitialized();
  var loggedIn = false;
  try {
    loggedIn = await AuthService.instance.restoreSession() != null;
  } catch (_) {
    // Oturum okunamazsa uygulama kapanmasın; Giriş ekranı açılır.
  }
  runApp(MyApp(startLoggedIn: loggedIn));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.startLoggedIn = false});

  /// Önceki oturum açık kaldıysa true: Giriş ekranı atlanır.
  final bool startLoggedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      // Renkler ve görünüm ayarları lib/app_theme.dart dosyasında.
      theme: AppTheme.night(),
      // Oturum açıksa doğrudan ana kabuk, değilse Giriş ekranı.
      home: startLoggedIn ? const MainShell() : const LoginScreen(),
    );
  }
}
