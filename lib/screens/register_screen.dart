// Hesap oluşturma ekranı: e-posta, şifre ve şifre tekrarı alır.
// Kullanıcı adı, e-posta doğrulandıktan sonra sorulur.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import 'auth_flow.dart';
import 'privacy_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with AuthActions {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _register() => runStep(
    () => AuthService.instance.register(
      _emailController.text,
      _passwordController.text,
      _confirmController.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.createAccount)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: AppStrings.email),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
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
            errorText(),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : _register,
              child: const Text(AppStrings.createAccount),
            ),
            const PrivacyLink(),
          ],
        ),
      ),
    );
  }
}
