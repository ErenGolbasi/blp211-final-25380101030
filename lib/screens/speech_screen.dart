// Sesli okuma ekranı: sonucu okuyacak kişiyi portresinden seçme ve otomatik
// okuma ayarı. Değişiklikler hemen telefona kaydedilir. Alınmamış sesler
// kilitlidir; "Markette gör" seçilirse sayfa true ile kapanır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/wallet.dart';
import '../services/speech_player.dart';
import '../services/speech_settings.dart';
import '../services/voice_catalog.dart';
import '../widgets/coins.dart';
import '../widgets/locked_dialog.dart';
import '../widgets/night_background.dart';
import '../widgets/voice_avatar.dart';

class SpeechScreen extends StatefulWidget {
  const SpeechScreen({super.key});

  @override
  State<SpeechScreen> createState() => _SpeechScreenState();
}

class _SpeechScreenState extends State<SpeechScreen> {
  VoiceCatalog? _catalog; // yüklenene kadar null
  SpeechSettings _settings = const SpeechSettings();
  bool _loadFailed = false;
  String? _talking; // kendini tanıtan sesin kimliği
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    SpeechPlayer.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _settings = await SpeechSettingsStore.instance.load();
      _catalog = await VoiceCatalog.load();
    } catch (_) {
      _loadFailed = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> _change(SpeechSettings settings) async {
    final before = _settings;
    setState(() => _settings = settings);
    try {
      await SpeechSettingsStore.instance.save(settings);
    } catch (_) {
      if (!mounted) return;
      setState(() => _settings = before);
      _showMessage(AppStrings.unexpectedError);
    }
  }

  // Dokunulan kişi seçilir ve kendini tanıtır; konuşurken dokunulursa susar.
  Future<void> _choose(Voice voice) async {
    if (_talking == voice.id) return _stop();
    setState(() => _talking = voice.id);
    _change(_settings.copyWith(voiceId: voice.id));
    try {
      await SpeechPlayer.instance.play(_catalog!.assets(voice, ['sample']));
    } catch (_) {
      if (mounted) _showMessage(AppStrings.readAloudFailed);
    }
    // Bu arada başkasına dokunulduysa konuşan odur.
    if (mounted && _talking == voice.id) setState(() => _talking = null);
  }

  Future<void> _showLocked(Voice voice) async {
    _stop();
    final name = AppStrings.voiceTitle(voice.name, voice.language);
    final goToMarket = await showLockedDialog(context, name, voice.item);
    if (goToMarket && mounted) Navigator.of(context).pop(true);
  }

  void _stop() {
    if (_talking == null) return;
    setState(() => _talking = null);
    SpeechPlayer.instance.stop();
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Widget _person(Voice voice, {required bool selected, required bool open}) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => open ? _choose(voice) : _showLocked(voice),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: 132,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    // Kilitli ses soluk görünür.
                    Opacity(
                      opacity: open ? 1 : .45,
                      child: VoiceAvatar(
                        voice: voice,
                        size: 124,
                        talking: _talking == voice.id,
                        selected: selected,
                      ),
                    ),
                    if (!open)
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: context.colors.card,
                        child: Icon(
                          Icons.lock,
                          size: 18,
                          color: context.colors.text,
                        ),
                      ),
                    if (selected)
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: context.colors.accent,
                        child: Icon(
                          Icons.check,
                          size: 20,
                          color: context.colors.onAccent,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  voice.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: selected ? context.colors.accent : null,
                  ),
                ),
                Text(
                  open ? voice.about : AppStrings.locked,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.colors.textSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(Wallet? wallet) {
    if (_loadFailed) {
      return const Center(child: Text(AppStrings.unexpectedError));
    }
    final catalog = _catalog;
    if (catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final selected = catalog.voice(_settings.voiceId);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text(AppStrings.autoRead),
          subtitle: Text(
            AppStrings.autoReadHint,
            style: TextStyle(color: context.colors.textSoft),
          ),
          value: _settings.autoRead,
          onChanged: (on) => _change(_settings.copyWith(autoRead: on)),
        ),
        const Divider(height: 32),
        Text(
          AppStrings.voicesTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.voiceNote,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.textSoft),
        ),
        // Diller, listede geçtikleri sırayla.
        for (final language in {
          for (final v in catalog.voices) v.language,
        }) ...[
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 4),
            child: Text(
              AppStrings.languageNames[language] ?? language,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: [
              for (final voice in catalog.voices)
                if (voice.language == language)
                  _person(
                    voice,
                    selected: voice.id == selected.id,
                    open: canUseVoice(voice, wallet),
                  ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        Text(
          AppStrings.voiceAiNote,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.textSoft, fontSize: 12),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.speechTitle)),
        body: WalletBuilder(builder: (context, wallet) => _body(wallet)),
      ),
    );
  }
}
