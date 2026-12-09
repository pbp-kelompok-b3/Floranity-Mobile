import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/care_fact_grid.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';

/// Halaman detail spesies dari Katalog Floranity.
class KatalogDetailScreen extends StatefulWidget {
  const KatalogDetailScreen({
    super.key,
    required this.spesies,
    this.detailTerkunci = false,
    this.detailLoader,
    this.onAddSpesies,
  });

  final Spesies spesies;
  final bool detailTerkunci;
  final Future<KatalogDetailResponse?> Function(int spesiesId)? detailLoader;
  final ValueChanged<Spesies>? onAddSpesies;

  @override
  State<KatalogDetailScreen> createState() => _KatalogDetailScreenState();
}

class _KatalogDetailScreenState extends State<KatalogDetailScreen> {
  late Spesies _spesies;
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
        _spesies = response.spesies;
        _detailTerkunci = response.detailTerkunci;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingDetail = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = resolveKoleksiMediaUrl(_spesies.gambar);
    final VoidCallback? addAction = widget.onAddSpesies == null
        ? null
        : () => widget.onAddSpesies!(_spesies);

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

          final photoCard = KoleksiPhotoZoomCard(
            heroTag: 'spesies-${_spesies.id}',
            imageUrl: imageUrl,
            placeholderIcon: Icons.eco_outlined,
            maxHeight: isWide ? 360 : 280,
            minHeight: 220,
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
                const KoleksiInfoBanner(
                  icon: Icons.lock_outline,
                  text: 'Perenual hanya membuka detail lengkap spesies ini untuk paket berbayar, jadi yang tampil di bawah adalah data ringkas.',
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
