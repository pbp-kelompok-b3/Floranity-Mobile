import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

/// Menentukan jumlah kolom grid responsif berdasarkan lebar konten.
int koleksiGridColumns(double width) {
  if (width < 360) return 1;
  if (width < 640) return 2;
  if (width < 980) return 3;
  return 4;
}

/// Banner informasi/offline ringkas yang dipakai bersama oleh tab Koleksi & Katalog.
class KoleksiInfoBanner extends StatelessWidget {
  const KoleksiInfoBanner({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: KoleksiColors.leafLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: KoleksiColors.leaf),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, color: KoleksiColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menampilkan dialog konfirmasi penghapusan tanaman dan mengembalikan hasil konfirmasi.
Future<bool> showDeleteTanamanDialog(
  BuildContext context,
  String namaPanggilan,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus tanaman'),
      content: Text(
        'Hapus $namaPanggilan? Tindakan ini tidak bisa dibatalkan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: KoleksiColors.danger,
            foregroundColor: Colors.white,
          ),
          child: const Text('Ya, hapus'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
