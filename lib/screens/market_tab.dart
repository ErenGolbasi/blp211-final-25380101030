// Market sekmesi: coin sayısı ve coinle alınan temalar, yazı tipleri, sesler.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_fonts.dart';
import '../app_looks.dart';
import '../app_strings.dart';
import '../app_theme.dart';
import '../models/shop_item.dart';
import '../models/wallet.dart';
import '../services/auth_service.dart';
import '../services/speech_player.dart';
import '../services/speech_settings.dart';
import '../services/theme_settings.dart';
import '../services/voice_catalog.dart';
import '../services/wallet_store.dart';
import '../widgets/coins.dart';
import '../widgets/font_preview.dart';
import '../widgets/look_preview.dart';
import '../widgets/notice_dialog.dart';
import '../widgets/stat_bars.dart';
import '../widgets/voice_avatar.dart';

/// Satılan bir şeyin karttaki hâli.
class _Offer {
  const _Offer({
    required this.item,
    required this.name,
    required this.about,
    required this.preview,
    required this.inUse,
    required this.use,
  });

  final ShopItem item;
  final String name;
  final String about;
  final Widget preview;
  final bool inUse;
  final VoidCallback use;
}

class MarketTab extends StatefulWidget {
  const MarketTab({super.key, this.active = true});

  /// Sekme şu an görünüyor mu? Görünmezken ses çalmaz.
  final bool active;

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  bool _buying = false; // çift dokunuşta iki kez alınmasın
  VoiceCatalog? _catalog; // yüklenene kadar sesler görünmez
  SpeechSettings _speech = const SpeechSettings();
  String? _talking; // kendini tanıtan sesin kimliği
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop);
    _loadVoices();
  }

  @override
  void didUpdateWidget(MarketTab old) {
    super.didUpdateWidget(old);
    if (!widget.active) _stop();
    // Ses, Profil'den değiştirilmiş olabilir.
    if (widget.active && !old.active) _loadVoices();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_talking != null) SpeechPlayer.instance.stop();
    super.dispose();
  }

  Future<void> _loadVoices() async {
    try {
      final catalog = await VoiceCatalog.load();
      final speech = await SpeechSettingsStore.instance.load();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _speech = speech;
      });
    } catch (_) {
      // Sesler okunamadı: temalar ve yazı tipleri yine satılır.
    }
  }

  // Alınmamış ses de kendini tanıtır; konuşurken dokunulursa susar.
  Future<void> _listen(Voice voice) async {
    if (_talking == voice.id) return _stop();
    setState(() => _talking = voice.id);
    try {
      await SpeechPlayer.instance.play(_catalog!.assets(voice, ['sample']));
    } catch (_) {
      if (mounted) _showMessage(AppStrings.readAloudFailed);
    }
    if (mounted && _talking == voice.id) setState(() => _talking = null);
  }

  void _stop() {
    if (_talking == null) return;
    _talking = null;
    SpeechPlayer.instance.stop();
    // Sekme değişirken çizim sürüyor olabilir; yenileme bir sonraki karede.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _useVoice(Voice voice) async {
    final settings = _speech.copyWith(voiceId: voice.id);
    try {
      await SpeechSettingsStore.instance.save(settings);
      if (mounted) setState(() => _speech = settings);
    } catch (_) {
      if (mounted) _showMessage(AppStrings.unexpectedError);
    }
  }

  void _showMessage(String text, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text), action: action));

  Future<void> _buy(_Offer offer, Wallet wallet) async {
    final name = offer.name;
    final price = offer.item.price;
    final missing = wallet.missingFor(offer.item);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: coinIcon,
        title: missing > 0
            ? AppStrings.notEnoughTitle
            : AppStrings.buyTitle(name),
        messages: [
          missing > 0
              ? AppStrings.coinsMissing(missing)
              : AppStrings.buyBody(price, wallet.coins - price),
        ],
        actions: [
          if (missing == 0)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.buy),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(missing > 0 ? AppStrings.close : AppStrings.cancel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _buying = true);
    var bought = false;
    try {
      bought = await WalletStore.instance.buy(
        AuthService.instance.currentUser!.id,
        offer.item,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _buying = false);
    if (!bought) return _showMessage(AppStrings.unexpectedError);
    _showMessage(
      AppStrings.bought(name),
      action: SnackBarAction(label: AppStrings.use, onPressed: offer.use),
    );
  }

  Widget _balance(Wallet wallet) {
    return GlassBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.coinsLabel,
            style: TextStyle(color: context.colors.textSoft),
          ),
          CoinCount(coins: wallet.coins, size: 34),
          const SizedBox(height: 8),
          Text(
            AppStrings.coinsToday(
              wallet.scansOn(DateTime.now()).length,
              dailyScanLimit,
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.coinsHow,
            style: TextStyle(color: context.colors.textSoft, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _button(_Offer offer, Wallet wallet) {
    if (!wallet.owns(offer.item)) {
      return FilledButton(
        onPressed: _buying ? null : () => _buy(offer, wallet),
        child: Text(AppStrings.coinPrice(offer.item.price)),
      );
    }
    return OutlinedButton(
      onPressed: offer.inUse ? null : offer.use,
      child: Text(offer.inUse ? AppStrings.inUse : AppStrings.use),
    );
  }

  Widget _card(_Offer offer, Wallet wallet) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassBox(
        child: Row(
          children: [
            offer.preview,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    offer.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    offer.about,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  const SizedBox(height: 12),
                  _button(offer, wallet),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );

  _Offer _lookOffer(AppLook look) => _Offer(
    item: look.item,
    name: AppStrings.lookNames[look.name]!,
    about: AppStrings.lookAbouts[look.name]!,
    preview: LookPreview(look: look),
    inUse: ThemeSettings.look.value.name == look.name,
    use: () => ThemeSettings.use(look),
  );

  _Offer _fontOffer(AppFont font) => _Offer(
    item: font.item,
    name: AppStrings.fontNames[font.name]!,
    about: AppStrings.fontAbouts[font.name]!,
    preview: FontPreview(font: font),
    inUse: ThemeSettings.font.value.name == font.name,
    use: () => ThemeSettings.useFont(font),
  );

  _Offer _voiceOffer(Voice voice) => _Offer(
    item: voice.item,
    name: AppStrings.voiceTitle(voice.name, voice.language),
    about: voice.about,
    preview: Semantics(
      button: true,
      label: AppStrings.listen,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _listen(voice),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            VoiceAvatar(voice: voice, size: 90, talking: _talking == voice.id),
            CircleAvatar(
              radius: 15,
              backgroundColor: context.colors.accent,
              child: Icon(
                _talking == voice.id ? Icons.stop : Icons.play_arrow,
                size: 20,
                color: context.colors.onAccent,
              ),
            ),
          ],
        ),
      ),
    ),
    inUse: _speech.voiceId == voice.id,
    use: () => _useVoice(voice),
  );

  @override
  Widget build(BuildContext context) {
    return WalletBuilder(
      failed: const Center(child: Text(AppStrings.unexpectedError)),
      builder: (context, wallet) {
        if (wallet == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _balance(wallet),
            _title(AppStrings.looksTitle),
            for (final look in appLooks)
              if (!look.free) _card(_lookOffer(look), wallet),
            _title(AppStrings.fontsTitle),
            for (final font in appFonts)
              if (!font.free) _card(_fontOffer(font), wallet),
            if (_catalog case final catalog?) ...[
              _title(AppStrings.voicesShopTitle),
              for (final voice in catalog.voices)
                if (voice.locked) _card(_voiceOffer(voice), wallet),
            ],
            // Yalnızca debug sürümünde görünür.
            if (kDebugMode)
              TextButton.icon(
                icon: const Icon(Icons.science_outlined),
                label: const Text(AppStrings.devAddCoins),
                onPressed: () => WalletStore.instance.addTestCoins(
                  AuthService.instance.currentUser!.id,
                ),
              ),
          ],
        );
      },
    );
  }
}
