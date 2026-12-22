// DENEME (yalnız geliştirme sürümünde): aynı şişe fotoğrafını hem aslıyla hem
// düzleştirilmiş hâliyle okuyup iki metni gösterir. Sonuca göre ya uygulamaya
// eklenecek ya da silinecek.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/cylinder_unwrap.dart';
import '../services/label_reader.dart';
import 'label_camera_screen.dart';

class DevCurveScreen extends StatefulWidget {
  const DevCurveScreen({super.key});

  @override
  State<DevCurveScreen> createState() => _DevCurveScreenState();
}

class _DevCurveScreenState extends State<DevCurveScreen> {
  bool _busy = false;
  Uint8List? _flatImage;
  String? _flatText;
  String? _originalText;
  String? _error;

  Future<void> _shoot() async {
    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const LabelCameraScreen(cylinderGuides: true),
      ),
    );
    if (path == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Asıl fotoğraf okununca silindiği için düzleştirme önce yapılır.
      final flat = await unwrapCylinder(
        await File(path).readAsBytes(),
        radiusFraction: 0.4,
      );
      final flatPath = '$path.flat.png';
      await File(flatPath).writeAsBytes(flat);
      final flatText = await LabelReader.instance.readText(flatPath);
      final originalText = await LabelReader.instance.readText(path);
      if (!mounted) return;
      setState(() {
        _flatImage = flat;
        _flatText = flatText;
        _originalText = originalText;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _section(String title, String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          AppStrings.devCurveSummary(title, text),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        SelectableText(text),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.devCurve)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: _busy ? null : _shoot,
            child: const Text(AppStrings.devCurveShoot),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null) Text(_error!),
          if (_flatImage != null) ...[
            const SizedBox(height: 16),
            Image.memory(_flatImage!, height: 240),
            _section(AppStrings.devCurveFlat, _flatText ?? ''),
            _section(AppStrings.devCurveOriginal, _originalText ?? ''),
          ],
        ],
      ),
    );
  }
}
