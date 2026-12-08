import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/care_fact_grid.dart';

/// Halaman detail satu tanaman koleksi dengan tautan ringkas ke modul Jurnal.
class TanamanDetailScreen extends StatefulWidget {
  const TanamanDetailScreen({
    super.key,
    required this.tanaman,
    this.onEdit,
    this.onDelete,
    this.onOpenCatalog,
    this.onOpenJournal,
  });

  final TanamanItem tanaman;
  final Future<TanamanItem?> Function(TanamanItem current)? onEdit;
  final Future<bool> Function(TanamanItem current)? onDelete;
  final VoidCallback? onOpenCatalog;
  final VoidCallback? onOpenJournal;

  @override
  State<TanamanDetailScreen> createState() => _TanamanDetailScreenState();
}

class _TanamanDetailScreenState extends State<TanamanDetailScreen> {
  late TanamanItem _tanaman;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _tanaman = widget.tanaman;
  }

  void _openImageZoom(String imageUrl) {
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
                        errorBuilder: (_, _, _) => const _LargePlantIcon(),
                      )
                    : const _LargePlantIcon(),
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

  Future<void> _handleEdit() async {
    if (widget.onEdit == null) return;
    final updated = await widget.onEdit!(_tanaman);
    if (updated != null && mounted) {
      setState(() => _tanaman = updated);
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tanaman'),
        content: Text(
          'Hapus ${_tanaman.namaPanggilan}? Tindakan ini tidak bisa dibatalkan.',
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

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    var deleted = true;
    try {
      if (widget.onDelete != null) {
        deleted = await widget.onDelete!(_tanaman);
      }
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }

    if (deleted && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final facts = [
      CareFactItem(
        icon: Icons.place_outlined,
        label: 'Lokasi',
        value: _tanaman.lokasi.isEmpty ? 'Belum diisi' : _tanaman.lokasi,
      ),
      CareFactItem(
        icon: Icons.calendar_today_outlined,
        label: 'Dirawat sejak',
        value: (_tanaman.tanggalMulai ?? '').isEmpty
            ? 'Belum diisi'
            : _tanaman.tanggalMulai!,
      ),
      CareFactItem(
        icon: Icons.wb_sunny_outlined,
        label: 'Kebutuhan cahaya',
        value: _tanaman.cahaya,
      ),
      CareFactItem(
        icon: Icons.water_drop_outlined,
        label: 'Kebutuhan air',
        value: _tanaman.penyiraman,
      ),
      CareFactItem(
        icon: Icons.speed_outlined,
        label: 'Tingkat kesulitan',
        value: _tanaman.tingkatKesulitan,
      ),
    ];

    return Scaffold(
      backgroundColor: KoleksiColors.paper,
      appBar: AppBar(
        title: Text(_tanaman.namaPanggilan),
        backgroundColor: KoleksiColors.surface,
        foregroundColor: KoleksiColors.leaf,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final imageUrl = KoleksiConfig.resolveMediaUrl(_tanaman.foto);
          final isWide = constraints.maxWidth >= 760;

          final photoCard = GestureDetector(
            onTap: () => _openImageZoom(imageUrl),
            child: Hero(
              tag: 'tanaman-${_tanaman.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: isWide ? 340 : 260,
                    minHeight: 210,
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
                              errorBuilder: (_, _, _) =>
                                  const _LargePlantIcon(),
                            )
                          : const _LargePlantIcon(),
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

          final infoColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _tanaman.namaPanggilan,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: KoleksiColors.leaf,
                ),
              ),
              if (_tanaman.namaIlmiah.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _tanaman.namaIlmiah,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontStyle: FontStyle.italic,
                    color: KoleksiColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              CareFactGrid(facts: facts),
              if (_tanaman.catatan.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KoleksiColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catatan tanaman',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: KoleksiColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _tanaman.catatan,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: KoleksiColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: widget.onEdit == null ? null : _handleEdit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KoleksiColors.leaf,
                      side: const BorderSide(color: KoleksiColors.leaf),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah info'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isDeleting ? null : _handleDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KoleksiColors.danger,
                      side: const BorderSide(color: KoleksiColors.danger),
                    ),
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus tanaman'),
                  ),
                  if (_tanaman.spesiesId != null &&
                      widget.onOpenCatalog != null)
                    OutlinedButton.icon(
                      onPressed: widget.onOpenCatalog,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KoleksiColors.leaf,
                        side: const BorderSide(color: KoleksiColors.border),
                      ),
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: const Text('Lihat spesies di katalog'),
                    ),
                ],
              ),
            ],
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 340, child: photoCard),
                          const SizedBox(width: 24),
                          Expanded(child: infoColumn),
                        ],
                      )
                    else ...[
                      photoCard,
                      const SizedBox(height: 18),
                      infoColumn,
                    ],
                    const SizedBox(height: 24),
                    const Divider(color: KoleksiColors.border),
                    const SizedBox(height: 14),
                    const Text(
                      'Jurnal pertumbuhan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: KoleksiColors.leaf,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: KoleksiColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: KoleksiColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: KoleksiColors.leafLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.menu_book_outlined,
                                  color: KoleksiColors.leaf,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_tanaman.jumlahJurnal} catatan pertumbuhan',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: KoleksiColors.leaf,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Riwayat perawatan dan catatan perkembangan terhubung ke modul Jurnal.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: KoleksiColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: widget.onOpenJournal,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: KoleksiColors.leaf,
                              side: const BorderSide(color: KoleksiColors.leaf),
                            ),
                            icon: const Icon(Icons.open_in_new, size: 17),
                            label: const Text('Buka di modul Jurnal'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LargePlantIcon extends StatelessWidget {
  const _LargePlantIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.local_florist_outlined,
        size: 72,
        color: KoleksiColors.leaf,
      ),
    );
  }
}
