import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_auth_state.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_auth_card.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_route.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_tab.dart';

/// Halaman utama modul Koleksi & Katalog dengan 2 tab: Koleksi Saya dan Katalog Spesies.
class KoleksiPage extends StatefulWidget {
  const KoleksiPage({
    super.key,
    this.apiClient,
    this.cache,
    this.authState,
    this.provider,
    this.usePreviewData = false,
  });

  final KoleksiApiClient? apiClient;
  final KoleksiCache? cache;
  final KoleksiAuthState? authState;
  final KoleksiProvider? provider;
  final bool usePreviewData;

  @override
  State<KoleksiPage> createState() => _KoleksiPageState();
}

class _KoleksiPageState extends State<KoleksiPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late List<TanamanItem> _previewTanamanList;
  int _nextPreviewId = 100;

  KoleksiCache? _cache;
  KoleksiApiClient? _apiClient;
  KoleksiAuthState? _authState;
  KoleksiProvider? _provider;

  bool _ownsClient = false;
  bool _ownsAuthState = false;
  bool _ownsProvider = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleStateChange);
    _previewTanamanList = List<TanamanItem>.from(sampleTanamanList);

    if (!widget.usePreviewData) {
      _cache = widget.cache ?? widget.provider?.cache ?? KoleksiCache();
      if (widget.apiClient != null) {
        _apiClient = widget.apiClient;
      } else if (widget.provider != null) {
        _apiClient = widget.provider!.apiClient;
      } else {
        _apiClient = KoleksiApiClient(tokenProvider: () => _authState?.token);
        _ownsClient = true;
      }

      if (widget.authState != null) {
        _authState = widget.authState;
      } else if (widget.provider?.authState != null) {
        _authState = widget.provider!.authState;
      } else {
        _authState = KoleksiAuthState(apiClient: _apiClient, cache: _cache);
        _ownsAuthState = true;
      }

      if (widget.provider != null) {
        _provider = widget.provider;
      } else {
        _provider = KoleksiProvider(
          apiClient: _apiClient!,
          cache: _cache,
          authState: _authState,
        );
        _ownsProvider = true;
      }

      _authState!.addListener(_handleStateChange);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _initSession();
        }
      });
    }
  }

  void _handleStateChange() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initSession() async {
    final auth = _authState;
    final provider = _provider;
    if (auth == null || provider == null) return;

    if (!auth.isInitialized) {
      await auth.restoreSession();
    }
    if (!mounted) return;
    if (auth.isAuthenticated &&
        provider.koleksiStatus == KoleksiLoadStatus.idle) {
      await provider.loadKoleksi();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleStateChange);
    _tabController.dispose();
    _authState?.removeListener(_handleStateChange);
    if (_ownsProvider) _provider?.dispose();
    if (_ownsAuthState) _authState?.dispose();
    if (_ownsClient) _apiClient?.close();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  TanamanItem _copyPreviewWithId(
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

  Future<bool> _ensureAuthenticatedDialog() async {
    final auth = _authState;
    if (auth == null || auth.isAuthenticated) {
      return true;
    }

    final loggedIn = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KoleksiAuthCard(
                  authState: auth,
                  isDialog: true,
                  onLoginSuccess: () async {
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Batal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (loggedIn == true && mounted) {
      await _provider?.loadKoleksi();
      return true;
    }
    return false;
  }

  Future<void> _openCreateTanaman({SpesiesItem? fromSpesies}) async {
    if (!widget.usePreviewData) {
      final ready = await _ensureAuthenticatedDialog();
      if (!ready || !mounted) return;
    }

    final created = await Navigator.of(context).push<TanamanItem>(
      buildKoleksiRoute(TanamanFormScreen(initialSpesies: fromSpesies)),
    );
    if (created == null || !mounted) return;

    if (widget.usePreviewData) {
      final newItem = _copyPreviewWithId(
        created,
        id: _nextPreviewId++,
        jumlahJurnal: 0,
      );
      setState(() {
        _previewTanamanList.insert(0, newItem);
      });
      if (fromSpesies != null) {
        _tabController.animateTo(0);
      }
      _showSnackBar('${newItem.namaPanggilan} ditambahkan ke koleksi.');
      return;
    }

    final saved = await _provider!.createTanaman(
      Tanaman.fromPreviewItem(created),
    );
    if (!mounted) return;
    if (saved == null) {
      _showSnackBar(
        _provider!.koleksiError ?? 'Gagal menambahkan tanaman ke koleksi.',
      );
      return;
    }
    if (fromSpesies != null) {
      _tabController.animateTo(0);
    }
    _showSnackBar('${saved.namaPanggilan} ditambahkan ke koleksi.');
  }

  Future<TanamanItem?> _openEditTanaman(TanamanItem current) async {
    final updated = await Navigator.of(context).push<TanamanItem>(
      buildKoleksiRoute(TanamanFormScreen(existingTanaman: current)),
    );
    if (updated == null || !mounted) return null;

    if (widget.usePreviewData) {
      final saved = _copyPreviewWithId(
        updated,
        id: current.id,
        jumlahJurnal: current.jumlahJurnal,
      );
      setState(() {
        final index = _previewTanamanList.indexWhere((t) => t.id == current.id);
        if (index != -1) {
          _previewTanamanList[index] = saved;
        }
      });
      _showSnackBar('Info ${saved.namaPanggilan} berhasil diperbarui.');
      return saved;
    }

    final saved = await _provider!.updateTanaman(
      current.id,
      Tanaman.fromPreviewItem(updated),
    );
    if (!mounted) return null;
    if (saved == null) {
      _showSnackBar(
        _provider!.koleksiError ?? 'Gagal memperbarui info tanaman.',
      );
      return null;
    }
    _showSnackBar('Info ${saved.namaPanggilan} berhasil diperbarui.');
    return saved.toPreviewItem();
  }

  Future<bool> _handleDeleteTanaman(TanamanItem target) async {
    if (widget.usePreviewData) {
      setState(() {
        _previewTanamanList.removeWhere((t) => t.id == target.id);
      });
      _showSnackBar('${target.namaPanggilan} dihapus dari koleksi.');
      return true;
    }

    final ok = await _provider!.deleteTanaman(target.id);
    if (!mounted) return ok;
    if (ok) {
      _showSnackBar('${target.namaPanggilan} dihapus dari koleksi.');
    } else {
      _showSnackBar(_provider!.koleksiError ?? 'Gagal menghapus tanaman.');
    }
    return ok;
  }

  Future<void> _confirmQuickDelete(TanamanItem tanaman) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tanaman'),
        content: Text(
          'Hapus ${tanaman.namaPanggilan}? Tindakan ini tidak bisa dibatalkan.',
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
    if (confirmed == true && mounted) {
      await _handleDeleteTanaman(tanaman);
    }
  }

  void _openJournalModule(TanamanItem tanaman) {
    if (widget.usePreviewData) {
      _showSnackBar(
        'Akan terhubung ke modul Jurnal untuk ${tanaman.namaPanggilan}.',
      );
      return;
    }

    Navigator.of(context).push<void>(
      buildKoleksiRoute(
        Scaffold(
          appBar: AppBar(
            title: const Text('Jurnal Pertumbuhan'),
            backgroundColor: KoleksiColors.surface,
            foregroundColor: KoleksiColors.leaf,
            elevation: 0,
          ),
          body: const JournalPage(),
        ),
      ),
    );
  }

  void _openCatalogFromTanaman(TanamanItem tanaman) {
    final spesiesId = tanaman.spesiesId;
    if (spesiesId == null) return;

    if (widget.usePreviewData) {
      final match = sampleSpesiesList
          .where((s) => s.id == spesiesId)
          .firstOrNull;
      if (match != null) {
        _openKatalogDetail(match);
      }
      return;
    }

    final initialMatch =
        _provider!.katalog
            .where((s) => s.id == spesiesId)
            .firstOrNull
            ?.toPreviewItem() ??
        SpesiesItem(
          id: spesiesId,
          namaUmum: tanaman.namaIlmiah.isNotEmpty
              ? tanaman.namaIlmiah
              : tanaman.namaPanggilan,
          namaIlmiah: tanaman.namaIlmiah,
          cahaya: tanaman.cahaya,
          penyiraman: tanaman.penyiraman,
          tingkatKesulitan: tanaman.tingkatKesulitan,
          gambar: tanaman.foto,
        );
    _openKatalogDetail(initialMatch);
  }

  Future<void> _openTanamanDetail(TanamanItem tanaman) async {
    await Navigator.of(context).push<bool>(
      buildKoleksiRoute(
        TanamanDetailScreen(
          tanaman: tanaman,
          onEdit: _openEditTanaman,
          onDelete: _handleDeleteTanaman,
          onOpenCatalog: tanaman.spesiesId == null
              ? null
              : () => _openCatalogFromTanaman(tanaman),
          onOpenJournal: () => _openJournalModule(tanaman),
        ),
      ),
    );
  }

  void _openKatalogDetail(SpesiesItem spesies) {
    Navigator.of(context).push<void>(
      buildKoleksiRoute(
        KatalogDetailScreen(
          spesies: spesies,
          detailLoader: widget.usePreviewData
              ? null
              : _provider!.fetchKatalogDetail,
          onAddSpesies: (selected) {
            Navigator.of(context).pop();
            _openCreateTanaman(fromSpesies: selected);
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
                _confirmQuickDelete(tanaman);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final auth = _authState;
    if (auth == null) return;
    await auth.logout();
    _provider?.clearKoleksiState();
    if (mounted) {
      _showSnackBar('Berhasil keluar dari akun koleksi.');
    }
  }

  Widget _buildAccountBanner() {
    final username = _authState?.username;
    final displayName = (username != null && username.isNotEmpty)
        ? '@$username'
        : 'Akun Floranity';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: KoleksiColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 18,
            color: KoleksiColors.leaf,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Masuk sebagai $displayName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KoleksiColors.ink,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _authState?.isBusy == true ? null : _handleLogout,
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Keluar'),
            style: TextButton.styleFrom(
              foregroundColor: KoleksiColors.leaf,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKoleksiTab() {
    if (widget.usePreviewData) {
      return KoleksiTab(
        items: _previewTanamanList,
        onSelectTanaman: _openTanamanDetail,
        onLongPressTanaman: _showQuickActions,
        onExploreCatalog: () => _tabController.animateTo(1),
      );
    }

    final auth = _authState!;
    if (!auth.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: KoleksiColors.leaf),
      );
    }

    if (!auth.isAuthenticated) {
      return KoleksiAuthCard(
        authState: auth,
        onLoginSuccess: () async {
          await _provider!.loadKoleksi();
          if (mounted) {
            _showSnackBar('Berhasil masuk. Koleksi dimuat.');
          }
        },
        onExploreCatalog: () => _tabController.animateTo(1),
      );
    }

    return KoleksiTab(
      provider: _provider,
      headerBanner: _buildAccountBanner(),
      onSelectTanaman: _openTanamanDetail,
      onLongPressTanaman: _showQuickActions,
      onExploreCatalog: () => _tabController.animateTo(1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate =
        _tabController.index == 0 &&
        (widget.usePreviewData || (_authState?.isAuthenticated ?? false));

    final scaffold = Scaffold(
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
                _buildKoleksiTab(),
                KatalogTab(
                  provider: widget.usePreviewData ? null : _provider,
                  onSelectSpesies: _openKatalogDetail,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateTanaman(),
              backgroundColor: KoleksiColors.leaf,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah tanaman'),
            )
          : null,
    );

    if (widget.usePreviewData) {
      return scaffold;
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KoleksiAuthState>.value(value: _authState!),
        ChangeNotifierProvider<KoleksiProvider>.value(value: _provider!),
      ],
      child: scaffold,
    );
  }
}
