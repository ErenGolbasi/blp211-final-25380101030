// Uyarı penceresi: ortada simge, başlık, açıklama ve alt alta düğmeler.

import 'package:flutter/material.dart';

import '../app_theme.dart';

class NoticeDialog extends StatelessWidget {
  const NoticeDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.messages,
    required this.actions,
    this.extra,
  });

  final IconData icon;
  final String title;
  final List<String> messages; // her biri ayrı satır
  final List<Widget> actions; // üstteki asıl düğme
  final Widget? extra; // yazıların altında, ör. şifre kutusu

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true, // klavye açılınca taşmasın
      icon: CircleAvatar(
        radius: 32,
        backgroundColor: context.colors.accentSoft,
        child: Icon(icon, size: 32, color: context.colors.accent),
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final message in messages) ...[
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSoft),
            ),
            const SizedBox(height: 8),
          ],
          ?extra,
        ],
      ),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: actions,
        ),
      ],
    );
  }
}
