// Açılıp kapanan hassasiyet kategorisi. Profil'de ve tanıtımda aynısı kullanılır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/sensitivity.dart';

class SensitivityGroupTile extends StatelessWidget {
  const SensitivityGroupTile({
    super.key,
    required this.group,
    required this.selected,
    required this.onChanged,
  });

  final SensitivityGroup group;

  /// İşaretli bütün hassasiyetlerin kimlikleri.
  final Set<String> selected;

  final void Function(String id, bool checked) onChanged;

  @override
  Widget build(BuildContext context) {
    final count = group.items.where((s) => selected.contains(s.id)).length;
    return ExpansionTile(
      shape: const Border(),
      title: Text(
        group.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      // Başlığın altında seçili sayısı yazar.
      subtitle: Text(
        AppStrings.selectedCount(count),
        style: TextStyle(
          color: count == 0 ? context.colors.textSoft : context.colors.accent,
        ),
      ),
      children: [for (final item in group.items) _checkbox(context, item)],
    );
  }

  Widget _checkbox(BuildContext context, Sensitivity item) {
    final hint = item.hint;
    return CheckboxListTile(
      title: Text(item.name),
      subtitle: hint == null
          ? null
          : Text(hint, style: TextStyle(color: context.colors.textSoft)),
      value: selected.contains(item.id),
      onChanged: (checked) => onChanged(item.id, checked == true),
    );
  }
}
