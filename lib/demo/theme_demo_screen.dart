// ATILABİLİR DEMO: Sadece temayı görmek için. Adım 2'de gerçek ekranlar
// yazılınca bu dosya silinecek.
import 'package:flutter/material.dart';

import '../app_theme.dart';

class ThemeDemoScreen extends StatefulWidget {
  const ThemeDemoScreen({super.key});

  @override
  State<ThemeDemoScreen> createState() => _ThemeDemoScreenState();
}

class _ThemeDemoScreenState extends State<ThemeDemoScreen> {
  // Profil bölümündeki kutucukların işaretli olup olmadığı.
  bool _gluten = true;
  bool _lactose = false;
  bool _vegan = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Okibi · Tema demosu')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionTitle('1. Giriş ekranı böyle görünecek'),
          const TextField(
            decoration: InputDecoration(labelText: 'Kullanıcı adı'),
          ),
          const SizedBox(height: 12),
          const TextField(
            obscureText: true,
            decoration: InputDecoration(labelText: 'Şifre'),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () {}, child: const Text('Giriş yap')),
          TextButton(onPressed: () {}, child: const Text('Hesap oluştur')),

          _sectionTitle('2. Ana ekrandaki düğmeler'),
          FilledButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Etiket tara'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Barkod okut'),
          ),

          _sectionTitle('3. Profilde hassasiyet seçimi'),
          Card(
            child: Column(
              children: [
                CheckboxListTile(
                  title: const Text('Gluten'),
                  value: _gluten,
                  onChanged: (v) => setState(() => _gluten = v!),
                ),
                CheckboxListTile(
                  title: const Text('Laktoz'),
                  value: _lactose,
                  onChanged: (v) => setState(() => _lactose = v!),
                ),
                CheckboxListTile(
                  title: const Text('Vegan'),
                  value: _vegan,
                  onChanged: (v) => setState(() => _vegan = v!),
                ),
              ],
            ),
          ),

          _sectionTitle('4. Sonuç kartları'),
          const _ResultCard(
            color: AppColors.safe,
            background: AppColors.safeBg,
            icon: Icons.check_circle_outline,
            title: 'Uygun',
            detail: 'Seçtiğiniz hassasiyetlerle çelişen bir madde bulunmadı.',
          ),
          const _ResultCard(
            color: AppColors.caution,
            background: AppColors.cautionBg,
            icon: Icons.error_outline,
            title: 'Dikkat',
            detail: '"Eser miktarda süt içerebilir" ifadesi var.',
          ),
          const _ResultCard(
            color: AppColors.danger,
            background: AppColors.dangerBg,
            icon: Icons.cancel_outlined,
            title: 'Uygun değil',
            detail: 'Buğday unu: gluten içerir.',
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textSoft,
        ),
      ),
    );
  }
}

/// Renkli sonuç kartı: solda ikon, sağda başlık ve açıklama.
class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.color,
    required this.background,
    required this.icon,
    required this.title,
    required this.detail,
  });

  final Color color;
  final Color background;
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(detail, style: const TextStyle(color: AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
