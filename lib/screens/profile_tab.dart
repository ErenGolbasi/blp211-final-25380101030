// Profil sekmesi: hassasiyet onay kutuları ve Kaydet düğmesi.

import 'package:flutter/material.dart';

import '../app_strings.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  // İşaretli hassasiyetler. Sekme IndexedStack içinde kaldığı için değişince kaybolmaz.
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    // Kaydet düğmesi listenin dışında, altta sabit durur.
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final item in AppStrings.sensitivities)
                CheckboxListTile(
                  title: Text(item),
                  value: _selected.contains(item),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _selected.add(item);
                    } else {
                      _selected.remove(item);
                    }
                  }),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text(AppStrings.saved))),
            child: const Text(AppStrings.save),
          ),
        ),
      ],
    );
  }
}
