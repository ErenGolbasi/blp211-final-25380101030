// Giriş yolunun ortak parçaları: hangi adımda hangi ekran açılır,
// düğmeye basınca bekleme ve hata nasıl gösterilir.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_backend.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import 'account_setup_screen.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';
import 'verify_email_screen.dart';

Widget screenFor(AuthStep step) => switch (step) {
  AuthStep.signedOut => const LoginScreen(),
  AuthStep.verifyEmail => const VerifyEmailScreen(),
  AuthStep.setup => const AccountSetupScreen(),
  AuthStep.ready => const MainShell(),
};

/// Adımın ekranını açar; geri tuşuyla önceki adıma dönülemez.
void goToStep(BuildContext context, AuthStep step) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => screenFor(step)),
    (_) => false,
  );
}

/// Yeni tamamlanan hesapta tanıtımı açar; tanıtım bitince ana kabuğa geçilir.
void startIntro(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (introContext) => OnboardingScreen(
        onDone: () => goToStep(introContext, AuthStep.ready),
      ),
    ),
    (_) => false,
  );
}

/// Giriş ekranlarının ortak davranışı: işlem sürerken düğmeler kapanır,
/// hata olursa yazısı [error] ile gösterilir.
mixin AuthActions<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;

  /// İşlem başarılıysa true döner.
  Future<bool> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    String? message;
    var ok = false;
    try {
      await action();
      ok = true;
    } on AuthFailure catch (e) {
      message = AppStrings.authError(e.error);
    } catch (e) {
      // İnternet ya da veritabanı hatası: düğme kilitli kalmasın.
      if (kDebugMode) debugPrint('Hesap işlemi hatası: $e');
      message = AppStrings.unexpectedError;
    }
    if (!mounted) return false;
    setState(() {
      busy = false;
      error = message;
    });
    return ok;
  }

  /// İşlemi yapar ve sonuçtaki adımın ekranına geçer.
  Future<void> runStep(Future<AuthStep> Function() action) async {
    late AuthStep step;
    final ok = await run(() async => step = await action());
    if (ok && mounted) goToStep(context, step);
  }

  Future<void> signOut() => runStep(() async {
    await AuthService.instance.logout();
    return AuthStep.signedOut;
  });

  Widget errorText() => error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(error!, style: TextStyle(color: context.colors.danger)),
        );
}

/// Uygulamanın ilk ekranı: açık oturuma bakar ve doğru ekranı gösterir.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with AuthActions {
  AuthStep? _step;

  @override
  void initState() {
    super.initState();
    // İlk çizimden sonra: run() içinde setState çağrılıyor.
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() =>
      run(() async => _step = await AuthService.instance.step());

  @override
  Widget build(BuildContext context) {
    final step = _step;
    if (step != null) return screenFor(step);
    return NightBackground(
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: error == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        AppStrings.accountLoadFailed,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _check,
                        child: const Text(AppStrings.retry),
                      ),
                      TextButton(
                        onPressed: signOut,
                        child: const Text(AppStrings.logout),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
