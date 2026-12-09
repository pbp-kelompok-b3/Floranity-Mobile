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
        const HomeHeading('Rawat tanaman bersama Floranity'),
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
            'Kenali spesies dan simpan tanamanmu.',
          ),
          (
            Icons.water_drop_outlined,
            'Log & Rekomendasi Cuaca',
            'Catat perawatan dan cek saran penyiraman.',
          ),
          (
            Icons.forum_outlined,
            'Forum & Observasi Komunitas',
            'Jelajahi ruang diskusi dan pengamatan tanaman.',
          ),
          (
            Icons.person_outline,
            'Akun',
            'Kelola profil dan akses koleksi pribadimu.',
          ),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: KoleksiColors.leaf),
            title: Text(title),
            subtitle: Text(description),
          ),
      ],
    ),
  );
}
