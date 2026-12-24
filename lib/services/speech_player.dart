// Hazır ses kayıtlarını arka arkaya çalar. Testlerde `SpeechPlayer.instance`
// sahtesiyle değiştirilir.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

abstract class SpeechPlayer {
  static SpeechPlayer instance = AssetSpeechPlayer();

  /// Kayıtları sırayla çalar; hepsi bitince ya da [stop] çağrılınca tamamlanır.
  /// Kayıt açılamazsa hata verir.
  Future<void> play(List<String> assets);

  Future<void> stop();
}

class AssetSpeechPlayer implements SpeechPlayer {
  AudioPlayer? _player;
  Completer<void>? _clip; // çalan kaydın bitişi
  int _turn = 0; // her okuma ve durdurma sırayı ilerletir
  bool _playing = false;

  // Çalıcı ilk okumada kurulur.
  Future<AudioPlayer> _open() async {
    final existing = _player;
    if (existing != null) return existing;
    final player = _player = AudioPlayer()
      ..audioCache = AudioCache(prefix: ''); // yollar 'assets/' ile başlıyor
    player.onPlayerComplete.listen(
      (_) => _endClip(),
      onError: (Object error) => _endClip(error),
    );
    // Arkada müzik varsa durmaz, okuma sürerken kısılır.
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.duckOthers).build(),
    );
    return player;
  }

  void _endClip([Object? error]) {
    final clip = _clip;
    _clip = null;
    if (clip == null) return;
    error == null ? clip.complete() : clip.completeError(error);
  }

  @override
  Future<void> play(List<String> assets) async {
    await stop();
    final turn = ++_turn;
    _playing = true;
    try {
      final player = await _open();
      for (final asset in assets) {
        if (turn != _turn) return;
        final clip = _clip = Completer<void>();
        // Hata, aşağıda beklenmeye başlamadan gelirse de kaybolmasın.
        clip.future.ignore();
        await player.play(AssetSource(asset));
        if (turn != _turn) {
          // Kayıt açılırken durduruldu; yeni okuma başlamadıysa sustur.
          if (!_playing) await player.stop();
          return;
        }
        // Bitiş haberi hiç gelmezse okuma takılı kalmasın.
        await clip.future.timeout(const Duration(seconds: 30));
      }
    } finally {
      if (turn == _turn) _playing = false;
    }
  }

  @override
  Future<void> stop() async {
    if (!_playing) return;
    _turn++;
    _playing = false;
    _endClip();
    await _player?.stop();
  }
}
