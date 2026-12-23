// Profil sekmesi: hassasiyet onay kutuları ve Kaydet düğmesi.
// Seçimler giriş yapmış hesaba bağlı olarak veritabanına kaydedilir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../services/auth_backend.dart';
import '../services/profile_store.dart';
import '../widgets/delete_account_dialog.dart';
import 'auth_flow.dart';
import 'privacy_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  // İşaretli hassasiyetlerin kimlikleri (ör. 'gluten').
  // Sekme IndexedStack içinde kaldığı için sekme değişince kaybolmaz.
  final Set<String> _selected = {};

  bool _loading = true; // Kayıtlı seçimler okunurken true.
  bool _loadFailed = false; // Okuma hata verdiyse true.
  bool _saving = false; // Kaydetme sürerken düğme kapalı.

  String get _userId => AuthService.instance.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Sekme açılınca bu hesabın kayıtlı seçimlerini okur.
  Future<void> _load() async {
    try {
      final saved = await ProfileStore.instance.load(_userId);
      _selected.addAll(saved);
    } catch (_) {
      _loadFailed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    String message = AppStrings.saved;
    try {
      await ProfileStore.instance.save(_userId, _selected);
    } catch (_) {
      message = AppStrings.unexpectedError;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Hesap silme penceresi; silindiyse Giriş ekranına döner.
  Future<void> _deleteAccount() async {
    final AuthAccount? account;
    try {
      account = await AuthService.instance.account();
    } catch (_) {
      return;
    }
    if (account == null || !mounted) return;
    final hasPassword = account.hasPassword;
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(hasPassword: hasPassword),
    );
    if (deleted != true || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(AppStrings.accountDeleted)));
    goToStep(context, AuthStep.signedOut);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadFailed) {
      return const Center(child: Text(AppStrings.unexpectedError));
    }
    // Kaydet düğmesi listenin dışında, altta sabit durur.
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final item in AppStrings.sensitivities)
                CheckboxListTile(
                  title: Text(item.name),
                  value: _selected.contains(item.id),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _selected.add(item.id);
                    } else {
                      _selected.remove(item.id);
                    }
                  }),
                ),
              const Divider(height: 32),
              const PrivacyLink(),
              TextButton(
                onPressed: _deleteAccount,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text(AppStrings.deleteAccount),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text(AppStrings.save),
          ),
        ),
      ],
    );
  }
}
