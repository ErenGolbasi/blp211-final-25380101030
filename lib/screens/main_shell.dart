// Giriş sonrası açılan ana kabuk. Geçici iskelet: Görev 4'te alt sekmelerle doldurulacak.

import 'package:flutter/material.dart';

import '../app_strings.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.appName)),
      body: const SizedBox.shrink(),
    );
  }
}
