// E-posta doğrulama ekranı: gönderilen bağlantıya dokunulması beklenir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import 'auth_flow.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with AuthActions {
  String _email = '';

  @override
  void initState() {
    super.initState();
    final failure = AuthService.instance.verificationError;
    if (failure != null) error = AppStrings.authError(failure);
    _loadEmail();
  }

  Future<void> _loadEmail() async {
    final account = await AuthService.instance.account();
    if (mounted && account != null) setState(() => _email = account.email);
  }

  Future<void> _confirm() async {
    late AuthStep step;
    final ok = await run(
      () async => step = await AuthService.instance.confirmVerified(),
    );
    if (!ok || !mounted) return;
    if (step == AuthStep.verifyEmail) {
      setState(() => error = AppStrings.notVerifiedYet);
    } else {
      goToStep(context, step);
    }
  }

  Future<void> _resend() async {
    if (!await run(AuthService.instance.resendVerification) || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.verificationSent)));
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.verifyTitle)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.mark_email_unread_outlined,
              size: 72,
              color: context.colors.accent,
            ),
            const SizedBox(height: 16),
            Text(
              AuthService.instance.verificationError == null
                  ? AppStrings.verifyBody(_email)
                  : AppStrings.verifyNotSent(_email),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            errorText(),
            if (AuthService.instance.verificationError == null) ...[
              const SizedBox(height: 20),
              const _SpamNotice(),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy ? null : _confirm,
              child: const Text(AppStrings.verified),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: busy ? null : _resend,
              child: const Text(AppStrings.resend),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: busy ? null : signOut,
              child: const Text(AppStrings.logout),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dikkat çeken sarı kutu: e-posta spam klasörüne düşmüş olabilir.
class _SpamNotice extends StatelessWidget {
  const _SpamNotice();

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.cautionBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.colors.caution),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.report_outlined, color: context.colors.caution),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.spamTitle,
                  style: texts.titleMedium?.copyWith(
                    color: context.colors.caution,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(AppStrings.spamBody, style: texts.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
