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
  });

  final IconData icon;
  final String title;
  final List<String> messages; // her biri ayrı satır
  final List<Widget> actions; // üstteki asıl düğme

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: CircleAvatar(
        radius: 32,
        backgroundColor: AppColors.purpleLight,
        child: Icon(icon, size: 32, color: AppColors.purple),
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final message in messages) ...[
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSoft),
            ),
            const SizedBox(height: 8),
          ],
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
