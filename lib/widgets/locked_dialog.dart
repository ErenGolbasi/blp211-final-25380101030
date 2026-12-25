// Kilitli bir tema ya da yazı tipine dokununca açılan pencere.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../models/shop_item.dart';
import 'notice_dialog.dart';

/// "Markette gör" seçilirse true döner.
Future<bool> showLockedDialog(
  BuildContext context,
  String name,
  ShopItem item,
) async {
  final goToMarket = await showDialog<bool>(
    context: context,
    builder: (context) => NoticeDialog(
      icon: Icons.lock_outline,
      title: AppStrings.lockedTitle(name),
      messages: [AppStrings.lockedBody(item.price)],
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(AppStrings.seeInMarket),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
  return goToMarket ?? false;
}
