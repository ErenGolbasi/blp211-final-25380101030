// Sonuç ekranındaki "Sesli oku" / "Durdur" düğmesi.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/speech_player.dart';
import '../services/speech_settings.dart';
import '../services/voice_catalog.dart';
import 'voice_avatar.dart';

class SpeechButton extends StatefulWidget {
  const SpeechButton({super.key, required this.lines, required this.fresh});

  /// Okunacak cümlelerin kimlikleri.
  final List<String> lines;

  /// Yeni tarama mı? Otomatik okuma yalnız bunda çalışır.
  final bool fresh;

  @override
  State<SpeechButton> createState() => _SpeechButtonState();
}

class _SpeechButtonState extends State<SpeechButton> {
  bool _reading = false;
  Voice? _voice; // okuyan kişi; ilk okumadan önce null
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Uygulama arka plana geçince ses sürmesin.
    _lifecycle = AppLifecycleListener(onHide: _stop);
    if (widget.fresh) _autoRead();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_reading) SpeechPlayer.instance.stop();
    super.dispose();
  }

  Future<void> _autoRead() async {
    try {
      final settings = await SpeechSettingsStore.instance.load();
      if (settings.autoRead && mounted && !_reading) await _read();
    } catch (_) {
      // Ayar okunamadı: kendiliğinden okunmaz, düğme yine çalışır.
    }
  }

  Future<void> _read() async {
    setState(() => _reading = true);
    try {
      final settings = await SpeechSettingsStore.instance.load();
      final catalog = await VoiceCatalog.load();
      // Hazırlanırken durduruldu ya da sayfadan çıkıldı.
      if (!mounted || !_reading) return;
      final voice = catalog.voice(settings.voiceId);
      setState(() => _voice = voice);
      await SpeechPlayer.instance.play(catalog.assets(voice, widget.lines));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.readAloudFailed)));
    }
    if (mounted) setState(() => _reading = false);
  }

  void _stop() {
    if (!_reading) return;
    setState(() => _reading = false);
    SpeechPlayer.instance.stop();
  }

  @override
  Widget build(BuildContext context) {
    final voice = _voice;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: OutlinedButton.icon(
        // Okurken seçilen kişi konuşur.
        icon: _reading && voice != null
            ? VoiceAvatar(voice: voice, size: 40, talking: true)
            : const Icon(Icons.volume_up_outlined),
        label: Text(_reading ? AppStrings.stopReading : AppStrings.readAloud),
        onPressed: _reading ? _stop : _read,
      ),
    );
  }
}
