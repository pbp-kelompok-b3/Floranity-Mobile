import 'package:flutter/material.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

/// Jeda debounce pencarian pada kolom cari koleksi dan katalog.
const Duration koleksiSearchDebounce = Duration(milliseconds: 300);

/// Opsi filter dropdown untuk kebutuhan air dan cahaya di Katalog Spesies.
class FilterOption {
  const FilterOption({required this.code, required this.label});

  final String code;
  final String label;
}

const List<FilterOption> pilihanAir = [
  FilterOption(code: 'frequent', label: 'Sering'),
  FilterOption(code: 'average', label: 'Rata-rata'),
  FilterOption(code: 'minimum', label: 'Sedikit'),
  FilterOption(code: 'none', label: 'Tidak perlu'),
];

const List<FilterOption> pilihanCahaya = [
  FilterOption(code: 'full_sun', label: 'Matahari Penuh'),
  FilterOption(code: 'sun-part_shade', label: 'Matahari Sebagian'),
  FilterOption(code: 'part_shade', label: 'Teduh Sebagian'),
  FilterOption(code: 'full_shade', label: 'Teduh Penuh'),
];

const Map<String, Set<String>> koleksiAirLabels = {
  'frequent': {'sering', 'setiap hari'},
  'average': {'rata-rata', 'sedang', 'mingguan', 'kadang-kadang'},
  'minimum': {'sedikit', 'jarang'},
  'none': {'tidak perlu', 'sangat jarang', 'tidak ada'},
};

const Map<String, Set<String>> koleksiCahayaLabels = {
  'full_sun': {'matahari penuh'},
  'sun-part_shade': {'matahari sebagian'},
  'part_shade': {'teduh sebagian', 'cahaya tidak langsung', 'cahaya tersaring'},
  'full_shade': {'teduh penuh', 'cahaya rendah', 'teduh total', 'teduh'},
};

/// Mengubah path `/media/...` menjadi URL lengkap terhadap server API.
String resolveKoleksiMediaUrl(String rawUrl, {Uri? baseUrl}) {
  final cleaned = rawUrl.trim();
  if (cleaned.isEmpty) {
    return '';
  }
  if (cleaned.startsWith('/media/')) {
    final resolvedBase = baseUrl ?? Uri.parse(floranityBaseUrl);
    return resolvedBase.resolve(cleaned).toString();
  }
  return cleaned;
}

/// Menentukan jumlah kolom grid responsif berdasarkan lebar konten.
int koleksiGridColumns(double width) {
  if (width < 360) return 1;
  if (width < 640) return 2;
  if (width < 980) return 3;
  return 4;
}

/// Dekorasi standar input teks & dropdown modul Koleksi.
InputDecoration koleksiInputDecoration({
  String? label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
  double radius = 12,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: const BorderSide(color: KoleksiColors.border),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: KoleksiColors.surface,
    contentPadding: contentPadding,
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: KoleksiColors.leaf, width: 1.4),
    ),
  );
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

/// Kartu status kosong/error seragam untuk tab Koleksi dan Katalog.
class KoleksiStateCard extends StatelessWidget {
  const KoleksiStateCard({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.primaryAction = false,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool primaryAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: KoleksiColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: KoleksiColors.muted),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: KoleksiColors.muted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            if (primaryAction)
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: KoleksiColors.leaf,
                ),
                child: Text(actionLabel!),
              )
            else
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Kartu foto dengan animasi Hero, badge Perbesar, dan dialog zoom interaktif.
class KoleksiPhotoZoomCard extends StatelessWidget {
  const KoleksiPhotoZoomCard({
    super.key,
    required this.heroTag,
    required this.imageUrl,
    required this.placeholderIcon,
    required this.maxHeight,
    this.minHeight = 210,
  });

  final String heroTag;
  final String imageUrl;
  final IconData placeholderIcon;
  final double maxHeight;
  final double minHeight;

  Widget _buildPlaceholder() {
    return Center(
      child: Icon(placeholderIcon, size: 72, color: KoleksiColors.leaf),
    );
  }

  void _openImageZoom(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: AspectRatio(
                aspectRatio: 1,
                child: imageUrl.startsWith('http')
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => _buildPlaceholder(),
                      )
                    : _buildPlaceholder(),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
                tooltip: 'Tutup pratinjau',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openImageZoom(context),
      child: Hero(
        tag: heroTag,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxHeight: maxHeight,
              minHeight: minHeight,
            ),
            decoration: BoxDecoration(
              color: KoleksiColors.leafLight,
              border: Border.all(color: KoleksiColors.border),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                imageUrl.startsWith('http')
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildPlaceholder(),
                      )
                    : _buildPlaceholder(),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCCFFFFFF),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.zoom_in,
                          size: 16,
                          color: KoleksiColors.leaf,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Perbesar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: KoleksiColors.leaf,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
