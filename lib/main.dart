import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Okibi',
      // Renkler ve görünüm ayarları lib/app_theme.dart dosyasında.
      theme: AppTheme.light(),
      // Uygulama Giriş ekranıyla açılır.
      home: const LoginScreen(),
    );
  }
}
