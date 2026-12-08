import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/care_fact_grid.dart';

/// Halaman detail spesies dari Katalog Floranity.
class KatalogDetailScreen extends StatefulWidget {
  const KatalogDetailScreen({
    super.key,
    required this.spesies,
    this.detailTerkunci = false,
    this.onAddToCollection,
    this.detailLoader,
    this.onAddSpesies,
  });

  final SpesiesItem spesies;
  final bool detailTerkunci;
  final VoidCallback? onAddToCollection;
  final Future<KatalogDetailResponse?> Function(int spesiesId)? detailLoader;
  final ValueChanged<SpesiesItem>? onAddSpesies;

  @override
  State<KatalogDetailScreen> createState() => _KatalogDetailScreenState();
}

class _KatalogDetailScreenState extends State<KatalogDetailScreen> {
  late SpesiesItem _spesies;
  late bool _detailTerkunci;
  bool _isLoadingDetail = false;

  @override
  void initState() {
    super.initState();
    _spesies = widget.spesies;
    _detailTerkunci = widget.detailTerkunci;
    if (widget.detailLoader != null) {
      _loadDetail();
    }
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoadingDetail = true);
    try {
      final response = await widget.detailLoader!(_spesies.id);
      if (!mounted || response == null) return;
      setState(() {
        _spesies = response.spesies.toPreviewItem();
        _detailTerkunci = response.detailTerkunci;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingDetail = false);
      }
    }
  }

  void _openImageZoom(BuildContext context, String imageUrl) {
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
                        errorBuilder: (_, _, _) => const _LargeSpeciesIcon(),
                      )
                    : const _LargeSpeciesIcon(),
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
    final imageUrl = KoleksiConfig.resolveMediaUrl(_spesies.gambar);
    final VoidCallback? addAction = widget.onAddSpesies != null
        ? () => widget.onAddSpesies!(_spesies)
        : widget.onAddToCollection;

    final facts = [
      CareFactItem(
        icon: Icons.wb_sunny_outlined,
        label: 'Kebutuhan cahaya',
        value: _spesies.cahaya,
      ),
      CareFactItem(
        icon: Icons.water_drop_outlined,
        label: 'Kebutuhan air',
        value: _spesies.penyiraman,
      ),
      CareFactItem(
        icon: Icons.speed_outlined,
        label: 'Tingkat kesulitan',
        value: _spesies.tingkatKesulitan,
      ),
      CareFactItem(
        icon: Icons.autorenew,
        label: 'Siklus hidup',
        value: _spesies.siklus,
      ),
      CareFactItem(
        icon: Icons.account_tree_outlined,
        label: 'Famili',
        value: _spesies.famili,
      ),
      CareFactItem(
        icon: Icons.home_outlined,
        label: 'Cocok dalam ruangan',
        value: _spesies.dalamRuangan,
      ),
    ];

    return Scaffold(
      backgroundColor: KoleksiColors.paper,
      appBar: AppBar(
        title: Text(_spesies.namaUmum),
        backgroundColor: KoleksiColors.surface,
        foregroundColor: KoleksiColors.leaf,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          final photoCard = GestureDetector(
            onTap: () => _openImageZoom(context, imageUrl),
            child: Hero(
              tag: 'spesies-${_spesies.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: isWide ? 360 : 280,
                    minHeight: 220,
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
                                  const _LargeSpeciesIcon(),
                            )
                          : const _LargeSpeciesIcon(),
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

          final detailContent = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoadingDetail) ...[
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(4)),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: KoleksiColors.leaf,
                    backgroundColor: KoleksiColors.leafLight,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                _spesies.namaUmum,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: KoleksiColors.leaf,
                ),
              ),
              if (_spesies.namaIlmiah.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _spesies.namaIlmiah,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontStyle: FontStyle.italic,
                    color: KoleksiColors.muted,
                  ),
                ),
              ],
              if (_detailTerkunci) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: KoleksiColors.leafLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: const Text(
                    'Perenual hanya membuka detail lengkap spesies ini untuk paket berbayar, jadi yang tampil di bawah adalah data ringkas.',
                    style: TextStyle(fontSize: 13, color: KoleksiColors.ink),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              CareFactGrid(facts: facts),
              if (_spesies.deskripsi.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: KoleksiColors.leaf,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KoleksiColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: Text(
                    _spesies.deskripsi,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: KoleksiColors.ink,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: addAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: KoleksiColors.leaf,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah ke koleksi saya'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KoleksiColors.leaf,
                      side: const BorderSide(color: KoleksiColors.leaf),
                    ),
                    child: const Text('Kembali ke katalog'),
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
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 340, child: photoCard),
                          const SizedBox(width: 24),
                          Expanded(child: detailContent),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          photoCard,
                          const SizedBox(height: 18),
                          detailContent,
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

class _LargeSpeciesIcon extends StatelessWidget {
  const _LargeSpeciesIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.eco_outlined, size: 72, color: KoleksiColors.leaf),
    );
  }
}
