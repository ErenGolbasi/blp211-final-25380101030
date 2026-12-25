// Tanıtım: karşılama, hassasiyet seçimi, tarama yolları ve renkler (SPEC 1.29).
// Hesap tamamlanınca bir kez, sonra istenirse Profil'den açılır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../services/profile_store.dart';
import '../widgets/intro_pages.dart';
import '../widgets/night_background.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initial,
    this.onSaved,
    required this.onDone,
  });

  /// Baştan işaretli seçimler; null ise hesaptan okunur.
  final Set<String>? initial;

  /// Seçimler kaydedilince çağrılır.
  final void Function(Set<String> selected)? onSaved;

  /// "Başla" ya da "Geç".
  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 4;
  static const _pickPage = 1;

  final PageController _controller = PageController();
  int _page = 0;
  bool _busy = false; // hızlı çift dokunuş sayfa atlatmasın

  // Hesaptaki seçimler; okunana kadar ya da okunamazsa null.
  // Okunamadan kaydedilseydi hesaptaki seçimlerin üstüne yazılırdı.
  Set<String>? _selected;
  bool _loadFailed = false;
  bool _changed = false; // kaydedilmemiş değişiklik var mı?

  final String _userId = AuthService.instance.currentUser!.id;
  final String _username = AuthService.instance.currentUser!.username;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    if (_selected == null) _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    Set<String>? saved;
    try {
      saved = Set.of(await ProfileStore.instance.load(_userId));
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _selected = saved;
      _loadFailed = saved == null;
    });
  }

  void _toggle(String id, bool checked) => setState(() {
    checked ? _selected!.add(id) : _selected!.remove(id);
    _changed = true;
  });

  /// Değişiklik yoksa hiçbir şey yazmaz. Kaydedilemezse false.
  Future<bool> _save() async {
    if (!_changed) return true;
    final selected = Set.of(_selected!);
    try {
      await ProfileStore.instance.save(_userId, selected);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.unexpectedError)),
        );
      }
      return false;
    }
    _changed = false;
    widget.onSaved?.call(selected);
    return true;
  }

  Future<void> _goTo(int page) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
      return;
    }
    await _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    if (_busy) return;
    _busy = true;
    if (await _save() && mounted) {
      _page == _pageCount - 1 ? widget.onDone() : await _goTo(_page + 1);
    }
    _busy = false;
  }

  Future<void> _skip() async {
    if (_busy) return;
    _busy = true;
    if (await _save() && mounted) widget.onDone();
    _busy = false;
  }

  // Sayfa parmakla kaydırılınca da seçim kaydedilir.
  Future<void> _onPageChanged(int page) async {
    setState(() => _page = page);
    if (page == _pickPage) return;
    if (!await _save() && mounted) _controller.jumpToPage(_pickPage);
  }

  String get _nextLabel {
    if (_page == _pageCount - 1) return AppStrings.introStart;
    final selected = _selected;
    return _page == _pickPage && selected != null
        ? AppStrings.introContinueWith(selected.length)
        : AppStrings.continueLabel;
  }

  Widget _dots() => Semantics(
    label: AppStrings.introPage(_page + 1, _pageCount),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _pageCount; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == _page ? 24 : 8,
            height: 8,
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: i == _page ? context.colors.accent : context.colors.border,
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Geri tuşu önce bir önceki sayfaya döner.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_page - 1);
      },
      child: NightBackground(
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _page == _pageCount - 1
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: TextButton(
                              onPressed: _skip,
                              child: const Text(AppStrings.introSkip),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: _onPageChanged,
                    children: [
                      IntroWelcome(username: _username),
                      IntroPick(
                        selected: _selected,
                        failed: _loadFailed,
                        onChanged: _toggle,
                      ),
                      const IntroScan(),
                      const IntroColors(),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _dots(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(_nextLabel, textAlign: TextAlign.center),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
