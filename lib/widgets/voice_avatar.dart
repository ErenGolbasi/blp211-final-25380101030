// Sesin sahibi gibi görünen yuvarlak portre; ses çalarken ağzı oynar.
// Kişiler çizimdir, gerçek değildir.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/voice_catalog.dart';
import 'motion.dart';

class VoiceAvatar extends StatefulWidget {
  const VoiceAvatar({
    super.key,
    required this.voice,
    required this.size,
    this.talking = false,
    this.selected = false,
  });

  final Voice voice;
  final double size;

  /// Şu an bu ses mi konuşuyor?
  final bool talking;
  final bool selected;

  @override
  State<VoiceAvatar> createState() => _VoiceAvatarState();
}

class _VoiceAvatarState extends State<VoiceAvatar>
    with SingleTickerProviderStateMixin {
  // Ağzın açık olduğu anlar; düzensiz olunca konuşma gibi görünür.
  static const _mouth = [1, 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 1];

  late final AnimationController _speech = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 110 * _mouth.length),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(VoiceAvatar old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    if (!widget.talking) {
      _speech.reset();
    } else if (canLoop(context) && !_speech.isAnimating) {
      _speech.repeat();
    }
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  Widget _face(String asset) => Image.asset(
    asset,
    width: widget.size,
    height: widget.size,
    fit: BoxFit.cover,
    // Adı yanında yazar; ekran okuyucu resmi ayrıca söylemesin.
    excludeFromSemantics: true,
    // Resim açılamazsa ses yine seçilebilsin.
    errorBuilder: (_, _, _) => const Icon(Icons.person),
  );

  @override
  Widget build(BuildContext context) {
    final glow = widget.talking || widget.selected;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (widget.talking)
            BoxShadow(
              color: context.colors.accent.withValues(alpha: 0.6),
              blurRadius: widget.size / 5,
              spreadRadius: widget.size / 40,
            ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: glow ? context.colors.accent : context.colors.border,
          width: glow ? widget.size / 30 : 1,
        ),
      ),
      child: ClipOval(
        child: AnimatedBuilder(
          animation: _speech,
          // İki resim de hazır durur; geçişte boşluk görünmez.
          builder: (context, _) => IndexedStack(
            index: widget.talking
                ? _mouth[(_speech.value * _mouth.length).floor() %
                      _mouth.length]
                : 0,
            children: [
              _face(widget.voice.portrait),
              _face(widget.voice.talkingPortrait),
            ],
          ),
        ),
      ),
    );
  }
}
