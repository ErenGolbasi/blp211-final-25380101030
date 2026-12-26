// Profil sekmesi: kategorilere ayrılmış hassasiyetler, kullanıcının kendi
// yasaklı maddeleri ve Kaydet düğmesi.
// Seçimler giriş yapmış hesaba bağlı olarak veritabanına kaydedilir.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/turkish_text.dart';
import '../services/auth_service.dart';
import '../services/auth_backend.dart';
import '../services/own_items.dart';
import '../services/profile_store.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/sensitivity_group_tile.dart';
import 'auth_flow.dart';
import 'privacy_screen.dart';
import 'fonts_screen.dart';
import 'looks_screen.dart';
import 'onboarding_screen.dart';
import 'speech_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.onOpenMarket});

  /// Kilitli bir temada "Markette gör" seçilince Market sekmesini açar.
  final VoidCallback onOpenMarket;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  // İşaretli hassasiyetlerin kimlikleri (ör. 'gluten') ve kullanıcının kendi
  // maddeleri (ör. 'own:tarçın').
  // Sekme IndexedStack içinde kaldığı için sekme değişince kaybolmaz.
  final Set<String> _selected = {};

  bool _loading = true; // Kayıtlı seçimler okunurken true.
  bool _loadFailed = false; // Okuma hata verdiyse true.
  bool _saving = false; // Kaydetme sürerken düğme kapalı.

  final TextEditingController _ownController = TextEditingController();
  String? _ownError; // madde kutusunun altındaki uyarı

  String get _userId => AuthService.instance.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ownController.dispose();
    super.dispose();
  }

  List<String> get _ownItems => _selected.where(isOwnItem).toList();

  // Kutudaki yazıyı listeye ekler. Sorun varsa uyarır ve false döner.
  bool _addOwnItems() {
    final text = _ownController.text;
    final written = text.split(',').where((part) => part.trim().isNotEmpty);
    if (written.isEmpty) {
      setState(() => _ownError = null);
      return true;
    }
    // Büyük harf ya da Türkçe harf farkı ayrı madde sayılmaz.
    final known = {for (final id in _ownItems) foldTurkish(id)};
    final added = <String>[];
    for (final part in written) {
      final parsed = parseOwnItems(part);
      if (parsed.isEmpty) {
        setState(() => _ownError = AppStrings.ownItemInvalid);
        return false;
      }
      if (known.add(foldTurkish(parsed.single))) added.add(parsed.single);
    }
    if (known.length > maxOwnItems) {
      setState(() => _ownError = AppStrings.ownItemsFull);
      return false;
    }
    setState(() {
      _selected.addAll(added);
      _ownError = null;
      _ownController.clear();
    });
    return true;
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
    // "Ekle"ye basılmadan yazılmış madde kaybolmasın.
    if (!_addOwnItems()) return;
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

  void _toggle(String id, bool checked) => setState(() {
    if (checked) {
      _selected.add(id);
    } else {
      _selected.remove(id);
    }
  });

  // Tanıtım buradaki işaretlerle başlar; orada kaydedilen seçim buraya da
  // yazılır, yoksa "Kaydet" eski işaretleri geri yazardı.
  void _replayIntro() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (introContext) => OnboardingScreen(
          initial: Set.of(_selected),
          onSaved: (saved) => setState(() {
            _selected
              ..clear()
              ..addAll(saved);
          }),
          onDone: () => Navigator.of(introContext).pop(),
        ),
      ),
    );
  }

  // "Kendi yasaklı maddelerim": yazı kutusu ve eklenen maddeler.
  Widget _ownSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.ownItemsTitle,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.ownItemsNote,
            style: TextStyle(color: context.colors.textSoft),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ownController,
            onSubmitted: (_) => _addOwnItems(),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: InputDecoration(
              hintText: AppStrings.ownItemHint,
              errorText: _ownError,
              errorMaxLines: 2,
              suffixIcon: IconButton(
                icon: const Icon(Icons.add),
                tooltip: AppStrings.addOwnItem,
                onPressed: _addOwnItems,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final id in _ownItems)
                InputChip(
                  label: Text(ownItemName(id)),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () => setState(() => _selected.remove(id)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Temalar, Yazı tipleri ya da Sesli okuma; "Markette gör" seçilirse true döner.
  Future<void> _openShelf(Widget screen) async {
    final goToMarket = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (goToMarket == true) widget.onOpenMarket();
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in AppStrings.sensitivityGroups)
                  SensitivityGroupTile(
                    group: group,
                    selected: _selected,
                    onChanged: _toggle,
                  ),
                _ownSection(),
                const Divider(height: 32),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text(AppStrings.looksTitle),
                  subtitle: Text(
                    AppStrings.looksRowHint,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openShelf(const LooksScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: const Text(AppStrings.fontsTitle),
                  subtitle: Text(
                    AppStrings.fontsRowHint,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openShelf(const FontsScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.volume_up_outlined),
                  title: const Text(AppStrings.speechTitle),
                  subtitle: Text(
                    AppStrings.speechRowHint,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openShelf(const SpeechScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text(AppStrings.introReplay),
                  subtitle: Text(
                    AppStrings.introReplayHint,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _replayIntro,
                ),
                const PrivacyLink(),
                TextButton(
                  onPressed: _deleteAccount,
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.danger,
                  ),
                  child: const Text(AppStrings.deleteAccount),
                ),
              ],
            ),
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
