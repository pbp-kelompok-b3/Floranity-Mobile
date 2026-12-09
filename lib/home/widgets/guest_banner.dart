import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import 'home_panel.dart';

class GuestBanner extends StatelessWidget {
  const GuestBanner({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin, onRegister;

  @override
  Widget build(BuildContext context) => HomePanel(
    tinted: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeHeading('Rawat tanamanmu'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(onPressed: onLogin, child: const Text('Masuk')),
            OutlinedButton(onPressed: onRegister, child: const Text('Daftar')),
          ],
        ),
        for (final (icon, title, description) in const [
          (
            Icons.local_florist_outlined,
            'Koleksi & Katalog',
            'Simpan tanaman dan kenali spesies.',
          ),
          (
            Icons.water_drop_outlined,
            'Log & Rekomendasi Cuaca',
            'Catat perawatan dan cek saran penyiraman.',
          ),
          (
            Icons.forum_outlined,
            'Forum & Observasi Komunitas',
            'Diskusi dan amati tanaman.',
          ),
          (Icons.person_outline, 'Profil & Akun', 'Kelola profil dan koleksi.'),
        ])
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: KoleksiColors.leaf),
            title: Text(title),
            subtitle: Text(description),
          ),
      ],
    ),
  );
}
