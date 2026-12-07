import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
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
                  onSelectTanaman: (tanaman) =>
                      _showSnackBar('Membuka detail ${tanaman.namaPanggilan}'),
                  onExploreCatalog: () => _tabController.animateTo(1),
                ),
                KatalogTab(
                  onSelectSpesies: (spesies) =>
                      _showSnackBar('Membuka panduan ${spesies.namaUmum}'),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showSnackBar(
                'Form tambah tanaman akan ditambahkan pada tahap berikutnya.',
              ),
              backgroundColor: KoleksiColors.leaf,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah tanaman'),
            )
          : null,
    );
  }
}
