// "Hesabımı sil" penceresi: uyarır, kimliği doğrular ve hesabı siler.
// Silindiyse true ile kapanır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../screens/auth_flow.dart';
import '../services/auth_service.dart';
import 'notice_dialog.dart';

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key, required this.hasPassword});

  /// false: Google hesabı; şifre yerine Google penceresi açılır.
  final bool hasPassword;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog>
    with AuthActions {
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final ok = await run(
      () => AuthService.instance.deleteAccount(
        password: widget.hasPassword ? _passwordController.text : null,
      ),
    );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    // Silme sürerken geri tuşu pencereyi kapatmasın.
    return PopScope(
      canPop: !busy,
      child: NoticeDialog(
        icon: Icons.person_remove_outlined,
        title: AppStrings.deleteAccountTitle,
        messages: [
          AppStrings.deleteAccountBody,
          widget.hasPassword
              ? AppStrings.deleteWithPassword
              : AppStrings.deleteWithGoogle,
        ],
        extra: Column(
          children: [
            if (widget.hasPassword)
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.password,
                ),
              ),
            errorText(),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: busy ? null : _delete,
            child: const Text(AppStrings.deleteAccount),
          ),
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
  }
}
