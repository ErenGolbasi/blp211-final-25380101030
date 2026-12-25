// Hesabı tamamlama ekranı: kullanıcı adı ve açık rıza (hesap başına bir kez).

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_rules.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import 'auth_flow.dart';
import 'privacy_screen.dart';

class AccountSetupScreen extends StatefulWidget {
  const AccountSetupScreen({super.key});

  @override
  State<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends State<AccountSetupScreen>
    with AuthActions {
  final _usernameController = TextEditingController();
  bool _consent = false; // KVKK: kutu işaretli gelmez, kullanıcı işaretler.

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  // Hesap tamamlanınca tanıtım açılır. Bu ekran hesap başına bir kez geldiği
  // için tanıtım da bir kez görünür; "görüldü" diye ayrıca saklanmaz.
  Future<void> _continue() async {
    late AuthStep step;
    final ok = await run(
      () async => step = await AuthService.instance.completeSetup(
        _usernameController.text,
      ),
    );
    if (!ok || !mounted) return;
    if (step == AuthStep.ready) {
      startIntro(context);
    } else {
      goToStep(context, step);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.setupTitle)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _usernameController,
              maxLength: maxUsernameLength,
              decoration: const InputDecoration(
                labelText: AppStrings.username,
                helperText: AppStrings.usernameHint,
              ),
            ),
            const SizedBox(height: 8),
            const PrivacyLink(),
            CheckboxListTile(
              value: _consent,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(AppStrings.consentText),
              onChanged: busy
                  ? null
                  : (checked) => setState(() => _consent = checked == true),
            ),
            errorText(),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy || !_consent ? null : _continue,
              child: const Text(AppStrings.continueLabel),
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
