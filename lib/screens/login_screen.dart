// Giriş ekranı: kullanıcı adı ve şifre ile giriş yapılır, hesap oluşturmaya gidilir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _error; // Kutuların altında gösterilecek hata, yoksa null.
  bool _busy = false; // Giriş sürerken düğmeyi devre dışı bırakır.

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final User? user;
    try {
      user = await AuthService.instance.login(
        _usernameController.text,
        _passwordController.text,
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
    if (!mounted) return; // Ekran bu arada kapandıysa devam etme.
    if (user == null) {
      setState(() {
        _busy = false;
        _error = AppStrings.loginError;
      });
      return;
    }
    // Başarılı: geri dönülemeyecek şekilde ana kabuğa geç.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  void _openRegister() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.appName)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Uygulama simgesi.
            Center(
              child: Container(
                width: 96,
                height: 96,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.orchid, AppColors.purple],
                  ),
                  boxShadow: [
                    BoxShadow(color: AppColors.violet, blurRadius: 36),
                  ],
                ),
                child: const Icon(
                  Icons.document_scanner_outlined,
                  size: 46,
                  color: Colors.white,
                ),
              ),
            ),
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: AppStrings.username),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              textInputAction:
                  TextInputAction.done, // Klavyede "bitti" düğmesi.
              onSubmitted: (_) {
                if (!_busy) _login(); // Klavyeden Enter ile de giriş yapılır.
              },
              decoration: const InputDecoration(labelText: AppStrings.password),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _login,
              child: const Text(AppStrings.login),
            ),
            TextButton(
              onPressed: _openRegister,
              child: const Text(AppStrings.createAccount),
            ),
          ],
        ),
      ),
    );
  }
}
