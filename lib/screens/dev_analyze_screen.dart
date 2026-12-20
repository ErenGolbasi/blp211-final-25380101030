// Geliştirme deneme sayfası: metni yapıştır, kural motorunu dene.
// Yalnızca debug sürümünde ana sayfadan açılır.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/analyzer.dart';
import '../services/auth_service.dart';
import '../services/dictionary_loader.dart';
import '../services/profile_store.dart';
import '../widgets/result_card.dart';

class DevAnalyzeScreen extends StatefulWidget {
  const DevAnalyzeScreen({super.key});

  @override
  State<DevAnalyzeScreen> createState() => _DevAnalyzeScreenState();
}

class _DevAnalyzeScreenState extends State<DevAnalyzeScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;
  ResultStatus? _status;
  String _detail = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final dictionary = await DictionaryLoader.load();
      final userId = AuthService.instance.currentUser!.id;
      final selected = await ProfileStore.instance.load(userId);
      final result =
          Analyzer(dictionary).analyze(_controller.text, selected);

      // Bulgu cümleleri için kuralın açıklaması kimlikle bulunur.
      final descriptions = {
        for (final rule in dictionary.sensitivities) rule.id: rule.description,
      };
      String detail;
      if (result.noSensitivitiesSelected) {
        detail = AppStrings.noSensitivitiesSelected;
      } else if (result.unreadable) {
        detail = AppStrings.unreadableText;
      } else {
        detail = result.findings
            .map((f) => AppStrings.describeFinding(
                f, descriptions[f.sensitivityId] ?? ''))
            .join('\n');
      }
      if (!mounted) return;
      setState(() {
        _status = result.status;
        _detail = detail;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppStrings.unexpectedError;
        _status = null;
        _busy = false;
      });
    }
  }

  String _title(ResultStatus status) {
    switch (status) {
      case ResultStatus.safe:
        return AppStrings.resultSafe;
      case ResultStatus.caution:
        return AppStrings.resultCaution;
      case ResultStatus.danger:
        return AppStrings.resultDanger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.devTryText)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: AppStrings.pasteIngredients,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _analyze,
            child: const Text(AppStrings.analyze),
          ),
          const SizedBox(height: 16),
          if (_error != null) Text(_error!),
          if (status != null)
            ResultCard(
              status: status,
              title: _title(status),
              detail: _detail,
            ),
        ],
      ),
    );
  }
}
