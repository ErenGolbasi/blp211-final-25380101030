// Aydınlatma metni ekranı ve ona giden bağlantı.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../privacy_notice.dart';
import '../widgets/night_background.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.privacyNotice)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final section in privacyNotice) ...[
              Text(section.title, style: titleStyle),
              const SizedBox(height: 4),
              Text(section.body),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Aydınlatma metni" bağlantısı; veri istenen her ekranda bulunur.
class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () =>
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
    child: const Text(AppStrings.privacyNotice),
  );
}
