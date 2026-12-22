// Ürün adını soran pencere. Kaydet → yazılan ad; Atla ya da boş ad → null.

import 'package:flutter/material.dart';

import '../app_strings.dart';

class ProductNameDialog extends StatefulWidget {
  const ProductNameDialog({super.key});

  @override
  State<ProductNameDialog> createState() => _ProductNameDialogState();
}

class _ProductNameDialogState extends State<ProductNameDialog> {
  // Yazı alanının içeriğini okumak için; ekran kapanınca bırakılır.
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    Navigator.of(context).pop(name.isEmpty ? null : name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.productNameTitle),
      content: TextField(
        controller: _controller,
        maxLength: 60,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: AppStrings.productNameHint),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.skip),
        ),
        FilledButton(onPressed: _save, child: const Text(AppStrings.save)),
      ],
    );
  }
}
