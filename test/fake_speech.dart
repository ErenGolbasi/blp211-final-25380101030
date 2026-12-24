// Ses çalmayan sahte oynatıcı: neyin okunacağını kaydeder.
import 'dart:async';

import 'package:okibi/services/speech_player.dart';

class FakeSpeechPlayer implements SpeechPlayer {
  /// Çalınması istenen kayıtlar, her okuma ayrı liste.
  final List<List<String>> played = [];
  int stops = 0;

  /// true: çalmak hata verir.
  bool fail = false;

  Completer<void>? _current;

  /// Son okuma bitmiş gibi yapar.
  void finish() {
    _current?.complete();
    _current = null;
  }

  @override
  Future<void> play(List<String> assets) {
    finish(); // yeni okuma eskisini bitirir
    if (fail) return Future.error(Exception('ses hatası'));
    played.add(assets);
    return (_current = Completer<void>()).future;
  }

  @override
  Future<void> stop() async {
    stops++;
    finish();
  }
}
