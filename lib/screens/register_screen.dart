// Hesap oluşturma ekranı: kullanıcı adı, şifre ve şifre tekrarı alır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // Servisin verdiği sonucu ekranda gösterilecek yazıya çevirir.
  String? _messageFor(RegisterResult result) {
    switch (result) {
      case RegisterResult.success:
        return null;
      case RegisterResult.usernameTaken:
        return AppStrings.usernameTaken;
      case RegisterResult.usernameTooShort:
        return AppStrings.usernameTooShort;
      case RegisterResult.passwordTooShort:
        return AppStrings.passwordTooShort;
      case RegisterResult.passwordsDoNotMatch:
        return AppStrings.passwordsDoNotMatch;
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final RegisterResult result;
    try {
      result = await AuthService.instance.register(
        _usernameController.text,
        _passwordController.text,
        _confirmController.text,
      );
    } catch (_) {
      // Veritabanı hatası gibi beklenmedik durumlarda düğme kilitli kalmasın.
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppStrings.unexpectedError;
      });
      return;
    }
    if (!mounted) return;
    if (result != RegisterResult.success) {
      setState(() {
        _busy = false;
        _error = _messageFor(result);
      });
      return;
    }
    // Mesajı geri dönmeden önce Giriş ekranının Scaffold'una gösteriyoruz;
    // messenger, ekran kapansa da yaşamaya devam eder.
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(AppStrings.accountCreated)));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.createAccount)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: AppStrings.username),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: AppStrings.password),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: AppStrings.passwordRepeat,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
  }
}
