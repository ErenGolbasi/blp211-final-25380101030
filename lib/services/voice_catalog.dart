// Uygulamayla gelen sesler: assets/voices/voices.json ve ses klasörleri.
// Yeni ses yalnız pakete eklenir (tool/voices); kullanıcı listeden seçer.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/shop_item.dart';
import '../models/wallet.dart';
import 'speech_settings.dart';

class Voice {
  const Voice({
    required this.id,
    required this.name,
    required this.language,
    required this.female,
    required this.about,
    this.locked = false,
  });

  /// Klasör adı, ör. 'tr_ada'. Telefonda seçim olarak bu saklanır.
  final String id;
  final String name;

  /// 'tr', 'en' ya da 'de'.
  final String language;
  final bool female;

  /// Portrenin altındaki kısa tanıtım, ör. 'Sıcak ve neşeli'.
  final String about;

  /// Marketten alınana kadar kilitli mi?
  final bool locked;

  ShopItem get item => ShopItem(ShopKind.voice, id);

  /// Çizim portre: gülümseyen ve konuşan hâli.
  String get portrait => 'assets/voices/$id/portrait.png';
  String get talkingPortrait => 'assets/voices/$id/portrait_talk.png';
}

class VoiceCatalog {
  const VoiceCatalog(this.voices, this.lines);

  factory VoiceCatalog.parse(String text) {
    final data = jsonDecode(text) as Map<String, dynamic>;
    return VoiceCatalog(
      [
        for (final voice in data['voices'] as List)
          Voice(
            id: voice['id'] as String,
            name: voice['name'] as String,
            language: voice['lang'] as String,
            female: voice['gender'] == 'female',
            about: voice['about'] as String,
            locked: voice['locked'] as bool? ?? false,
          ),
      ],
      {...(data['lines'] as List).cast<String>()},
    );
  }

  final List<Voice> voices;

  /// Her seste kaydı bulunan cümlelerin kimlikleri.
  final Set<String> lines;

  static VoiceCatalog? _cached;

  static Future<VoiceCatalog> load() async => _cached ??= VoiceCatalog.parse(
    await rootBundle.loadString('assets/voices/voices.json'),
  );

  /// Seçilen ses; seçim yoksa ya da ses kaldırıldıysa ilk ses.
  Voice voice(String? id) =>
      voices.firstWhere((v) => v.id == id, orElse: () => voices.first);

  /// Cümlelerin ses dosyaları. Kaydı olmayan cümle sessizce atlanmaz:
  /// uyarı kaybolmasın diye bir kez "Ayrıntılar ekranda yazıyor" denir.
  List<String> assets(Voice voice, List<String> ids) => {
    for (final id in ids)
      'assets/voices/${voice.id}/'
          '${lines.contains(id) ? id : 'details_on_screen'}.m4a',
  }.toList();
}

bool canUseVoice(Voice voice, Wallet? wallet) =>
    !voice.locked || (wallet?.owns(voice.item) ?? false);

/// Telefonda seçili sesi bu hesap almadıysa ilk (ücretsiz) sese döner.
Future<void> keepOwnedVoice(Wallet wallet) async {
  final store = SpeechSettingsStore.instance;
  final settings = await store.load();
  final catalog = await VoiceCatalog.load();
  if (canUseVoice(catalog.voice(settings.voiceId), wallet)) return;
  await store.save(settings.copyWith(voiceId: catalog.voices.first.id));
}
