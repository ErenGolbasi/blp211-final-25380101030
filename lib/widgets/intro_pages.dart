// Tanıtımın dört sayfası. Gezinme ve kayıt onboarding_screen.dart'tadır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../services/own_items.dart';
import 'motion.dart';
import 'record_style.dart';
import 'sensitivity_group_tile.dart';

/// Ortalanmış sayfa düzeni; sığmazsa kaydırılır.
class _IntroPage extends StatelessWidget {
  const _IntroPage({
    this.art,
    required this.title,
    this.body,
    this.children = const [],
  });

  final Widget? art;
  final String title;
  final String? body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final parts = [
      if (art != null)
        Padding(padding: const EdgeInsets.only(bottom: 32), child: art),
      Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
      if (body != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            body!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textSoft,
              fontSize: 16,
              height: 1.45,
            ),
          ),
        ),
      if (children.isNotEmpty) const SizedBox(height: 24),
      ...children,
    ];
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, part) in parts.indexed)
                Entrance(index: i, child: part),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1. sayfa: Okibi ne yapar?
class IntroWelcome extends StatelessWidget {
  const IntroWelcome({super.key, required this.username});

  final String username;

  @override
  Widget build(BuildContext context) => _IntroPage(
    art: const _LabelArt(),
    title: AppStrings.introWelcomeTitle(username),
    body: AppStrings.introWelcomeBody,
  );
}

// Örnek etiket: üstünden tarama çizgisi geçer, bulunan madde kırmızıdır.
class _LabelArt extends StatefulWidget {
  const _LabelArt();

  @override
  State<_LabelArt> createState() => _LabelArtState();
}

class _LabelArtState extends State<_LabelArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
    value: .5, // hareket kapalıysa çizgi ortada durur
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!canLoop(context)) {
      _line.stop();
    } else if (!_line.isAnimating) {
      _line.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: ShapeDecoration(
                    color: colors.card,
                    shape: context.shape.boxWith(colors.border),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: AppStrings.introLabelStart,
                      children: [
                        TextSpan(
                          text: AppStrings.introLabelFound,
                          style: TextStyle(
                            color: colors.danger,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const TextSpan(text: AppStrings.introLabelEnd),
                      ],
                    ),
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 18,
                      height: 1.6,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _line,
                    builder: (context, line) => Align(
                      alignment: Alignment(
                        0,
                        Curves.easeInOut.transform(_line.value) * 1.8 - .9,
                      ),
                      child: line,
                    ),
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(color: colors.accent, blurRadius: 14),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: ShapeDecoration(
                color: colors.dangerBg,
                shape: context.shape.boxWith(colors.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.close_rounded, color: colors.danger),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.introLabelReason,
                      style: TextStyle(color: colors.text),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 2. sayfa: hassasiyet seçimi. Önce sık seçilenler, istenirse tam liste.
class IntroPick extends StatefulWidget {
  const IntroPick({
    super.key,
    required this.selected,
    required this.failed,
    required this.onChanged,
  });

  /// Hesaptaki seçimler; okunmadıysa null.
  final Set<String>? selected;
  final bool failed;
  final void Function(String id, bool checked) onChanged;

  @override
  State<IntroPick> createState() => _IntroPickState();
}

class _IntroPickState extends State<IntroPick>
    with AutomaticKeepAliveClientMixin {
  bool _showAll = false;

  // Sık seçilenlerde olmayan ama açılışta seçili gelen maddeler; işareti
  // kaldırılınca yerinde kalsın diye bir kez belirlenir.
  late final List<String> _extra = [
    for (final id in widget.selected!)
      if (!AppStrings.commonSensitivityIds.contains(id)) id,
  ];

  // Sayfa değişip geri gelince açık liste kapanmasın.
  @override
  bool get wantKeepAlive => true;

  String _nameOf(String id) => isOwnItem(id)
      ? ownItemName(id)
      : AppStrings.sensitivities.firstWhere((s) => s.id == id).name;

  Widget _chip(String id) {
    return FilterChip(
      label: Text(_nameOf(id)),
      labelStyle: TextStyle(fontSize: 16, color: context.colors.text),
      checkmarkColor: context.colors.text,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      selected: widget.selected!.contains(id),
      onSelected: (checked) => widget.onChanged(id, checked),
    );
  }

  List<Widget> _choices(Set<String> selected) => _showAll
      ? [
          for (final group in AppStrings.sensitivityGroups)
            SensitivityGroupTile(
              group: group,
              selected: selected,
              onChanged: widget.onChanged,
            ),
        ]
      : [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final id in AppStrings.commonSensitivityIds) _chip(id),
              for (final id in _extra) _chip(id),
            ],
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => _showAll = true),
            child: const Text(AppStrings.introShowAll),
          ),
        ];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final selected = widget.selected;
    return _IntroPage(
      title: AppStrings.introPickTitle,
      body: widget.failed
          ? AppStrings.introPickFailed
          : AppStrings.introPickBody,
      children: [
        if (selected != null)
          ..._choices(selected)
        else if (!widget.failed)
          const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

/// 3. sayfa: Ana sayfadaki iki düğmenin küçük resimleri ve ne işe yaradıkları.
class IntroScan extends StatelessWidget {
  const IntroScan({super.key});

  Widget _way(
    BuildContext context, {
    required IconData icon,
    required OutlinedBorder shape,
    required Size size,
    required String title,
    required String body,
  }) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        children: [
          Container(
            width: size.width,
            height: size.height,
            decoration: ShapeDecoration(
              shape: shape,
              gradient: LinearGradient(colors: colors.scan),
            ),
            child: Icon(icon, size: size.height * .42, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSoft, height: 1.4),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _IntroPage(
    title: AppStrings.introScanTitle,
    children: [
      _way(
        context,
        icon: Icons.qr_code_scanner,
        shape: context.shape.scan,
        size: const Size(104, 104),
        title: AppStrings.scanBarcode,
        body: AppStrings.introBarcodeBody,
      ),
      _way(
        context,
        icon: Icons.document_scanner_outlined,
        shape: context.shape.button,
        size: const Size(200, 56),
        title: AppStrings.scanLabel,
        body: AppStrings.introLabelBody,
      ),
    ],
  );
}

/// 4. sayfa: üç renk ve ambalaj uyarısı.
class IntroColors extends StatelessWidget {
  const IntroColors({super.key});

  Widget _box(
    BuildContext context, {
    required ResultStatus status,
    required IconData icon,
    required Color background,
    required String title,
    required String body,
  }) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: background,
        shape: context.shape.boxWith(colors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 34, color: statusColor(status, colors)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: statusColor(status, colors),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(body, style: TextStyle(color: colors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _IntroPage(
    title: AppStrings.introColorsTitle,
    children: [
      _box(
        context,
        status: ResultStatus.safe,
        icon: Icons.check_rounded,
        background: context.colors.safeBg,
        title: AppStrings.resultSafe,
        body: AppStrings.introSafeBody,
      ),
      _box(
        context,
        status: ResultStatus.caution,
        icon: Icons.priority_high_rounded,
        background: context.colors.cautionBg,
        title: AppStrings.resultCaution,
        body: AppStrings.introCautionBody,
      ),
      _box(
        context,
        status: ResultStatus.danger,
        icon: Icons.close_rounded,
        background: context.colors.dangerBg,
        title: AppStrings.resultDanger,
        body: AppStrings.introDangerBody,
      ),
      const SizedBox(height: 8),
      Text(
        AppStrings.checkPackage,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.colors.textSoft),
      ),
    ],
  );
}
