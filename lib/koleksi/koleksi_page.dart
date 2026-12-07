import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_route.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_tab.dart';

/// Halaman utama modul Koleksi & Katalog dengan 2 tab: Koleksi Saya dan Katalog Spesies.
class KoleksiPage extends StatefulWidget {
  const KoleksiPage({super.key});

  @override
  State<KoleksiPage> createState() => _KoleksiPageState();
}

class _KoleksiPageState extends State<KoleksiPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late List<TanamanItem> _tanamanList;
  int _nextTanamanId = 100;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
    _tanamanList = List<TanamanItem>.from(sampleTanamanList);
  }

  void _handleTabChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  TanamanItem _copyTanamanWithId(
    TanamanItem source, {
    required int id,
    int? jumlahJurnal,
  }) {
    return TanamanItem(
      id: id,
      spesiesId: source.spesiesId,
      namaPanggilan: source.namaPanggilan,
      namaIlmiah: source.namaIlmiah,
      lokasi: source.lokasi,
      tanggalMulai: source.tanggalMulai,
      cahaya: source.cahaya,
      penyiraman: source.penyiraman,
      tingkatKesulitan: source.tingkatKesulitan,
      foto: source.foto,
      catatan: source.catatan,
      jumlahJurnal: jumlahJurnal ?? source.jumlahJurnal,
    );
  }

  Future<void> _openCreateTanaman({SpesiesItem? fromSpesies}) async {
    final created = await Navigator.of(context).push<TanamanItem>(
      buildKoleksiRoute(TanamanFormScreen(initialSpesies: fromSpesies)),
    );
    if (created == null || !mounted) return;

    final newItem = _copyTanamanWithId(
      created,
      id: _nextTanamanId++,
      jumlahJurnal: 0,
    );
    setState(() {
      _tanamanList.insert(0, newItem);
    });
    if (fromSpesies != null) {
      _tabController.animateTo(0);
    }
    _showSnackBar('${newItem.namaPanggilan} ditambahkan ke koleksi.');
  }

  Future<TanamanItem?> _openEditTanaman(TanamanItem current) async {
    final updated = await Navigator.of(context).push<TanamanItem>(
      buildKoleksiRoute(TanamanFormScreen(existingTanaman: current)),
    );
    if (updated == null || !mounted) return null;

    final saved = _copyTanamanWithId(
      updated,
      id: current.id,
      jumlahJurnal: current.jumlahJurnal,
    );
    setState(() {
      final index = _tanamanList.indexWhere((t) => t.id == current.id);
      if (index != -1) {
        _tanamanList[index] = saved;
      }
    });
    _showSnackBar('Info ${saved.namaPanggilan} berhasil diperbarui.');
    return saved;
  }

  Future<void> _openTanamanDetail(TanamanItem tanaman) async {
    await Navigator.of(context).push<bool>(
      buildKoleksiRoute(
        TanamanDetailScreen(
          tanaman: tanaman,
          onEdit: _openEditTanaman,
          onDelete: (target) async {
            setState(() {
              _tanamanList.removeWhere((t) => t.id == target.id);
            });
            _showSnackBar('${target.namaPanggilan} dihapus dari koleksi.');
            return true;
          },
          onOpenCatalog: tanaman.spesiesId == null
              ? null
              : () {
                  final match = sampleSpesiesList
                      .where((s) => s.id == tanaman.spesiesId)
                      .firstOrNull;
                  if (match != null) {
                    _openKatalogDetail(match);
                  }
                },
          onOpenJournal: () => _showSnackBar(
            'Akan terhubung ke modul Jurnal untuk ${tanaman.namaPanggilan}.',
          ),
        ),
      ),
    );
  }

  void _openKatalogDetail(SpesiesItem spesies) {
    Navigator.of(context).push<void>(
      buildKoleksiRoute(
        KatalogDetailScreen(
          spesies: spesies,
          onAddToCollection: () {
            Navigator.of(context).pop();
            _openCreateTanaman(fromSpesies: spesies);
          },
        ),
      ),
    );
  }

  void _showQuickActions(TanamanItem tanaman) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.visibility_outlined,
                color: KoleksiColors.leaf,
              ),
              title: const Text('Lihat detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openTanamanDetail(tanaman);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.edit_outlined,
                color: KoleksiColors.leaf,
              ),
              title: const Text('Ubah info'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openEditTanaman(tanaman);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: KoleksiColors.danger,
              ),
              title: const Text(
                'Hapus tanaman',
                style: TextStyle(color: KoleksiColors.danger),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                setState(() {
                  _tanamanList.removeWhere((t) => t.id == tanaman.id);
                });
                _showSnackBar('${tanaman.namaPanggilan} dihapus dari koleksi.');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KoleksiColors.paper,
      body: Column(
        children: [
          Container(
            color: KoleksiColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1048),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: KoleksiColors.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      color: KoleksiColors.leaf,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: KoleksiColors.leaf,
                    labelStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    tabs: const [
                      Tab(text: 'Koleksi Saya'),
                      Tab(text: 'Katalog Spesies'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                KoleksiTab(
                  items: _tanamanList,
                  onSelectTanaman: _openTanamanDetail,
                  onLongPressTanaman: _showQuickActions,
                  onExploreCatalog: () => _tabController.animateTo(1),
                ),
                KatalogTab(onSelectSpesies: _openKatalogDetail),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateTanaman(),
              backgroundColor: KoleksiColors.leaf,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah tanaman'),
            )
          : null,
    );
  }
}
