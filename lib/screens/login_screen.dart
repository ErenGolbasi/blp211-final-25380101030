// Giriş ekranı: e-posta ve şifre ya da Google ile giriş.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/google_logo.dart';
import '../widgets/night_background.dart';
import 'auth_flow.dart';
import 'privacy_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with AuthActions {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() => runStep(
    () => AuthService.instance.login(
      _emailController.text,
      _passwordController.text,
    ),
  );

  void _google() => runStep(AuthService.instance.loginWithGoogle);

  // Yazılan adrese şifre sıfırlama bağlantısı gönderir.
  Future<void> _forgotPassword() async {
    final ok = await run(
      () => AuthService.instance.sendPasswordReset(_emailController.text),
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(AppStrings.resetSent)));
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
                decoration: ShapeDecoration(
                  shape: context.shape.scan,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      context.colors.scan.first,
                      context.colors.scan.last,
                    ],
                  ),
                  shadows: [
                    BoxShadow(color: context.colors.scan[1], blurRadius: 36),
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
              autofillHints: const [AutofillHints.password],
              textInputAction:
                  TextInputAction.done, // Klavyede "bitti" düğmesi.
              onSubmitted: (_) {
                if (!busy) _login(); // Klavyeden Enter ile de giriş yapılır.
              },
              decoration: const InputDecoration(labelText: AppStrings.password),
            ),
            errorText(),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : _forgotPassword,
                child: const Text(AppStrings.forgotPassword),
              ),
            ),
            FilledButton(
              onPressed: busy ? null : _login,
              child: const Text(AppStrings.login),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy ? null : _google,
              icon: const GoogleLogo(),
              label: const Text(AppStrings.continueWithGoogle),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: busy
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    ),
              child: const Text(AppStrings.createAccount),
            ),
            const PrivacyLink(),
          ],
        ),
      ),
    );
  }
}
