import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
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
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';

/// Halaman utama modul Koleksi & Katalog dengan 2 tab: Koleksi Saya dan Katalog Spesies.
class KoleksiPage extends StatefulWidget {
  const KoleksiPage({
    super.key,
    this.apiClient,
    this.cache,
    this.authState,
    this.provider,
    this.active = true,
  });

  final KoleksiApiClient? apiClient;
  final KoleksiCache? cache;
  final KoleksiAuthState? authState;
  final KoleksiProvider? provider;
  final bool active;

  @override
  State<KoleksiPage> createState() => _KoleksiPageState();
}

class _KoleksiPageState extends State<KoleksiPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final KoleksiCache _cache;
  late final KoleksiApiClient _apiClient;
  late final KoleksiAuthState _authState;
  late final KoleksiProvider _provider;

  bool _ownsClient = false;
  bool _ownsAuthState = false;
  bool _ownsProvider = false;
  int? _accountUserId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleStateChange);

    final account =
        widget.authState?.account ??
        widget.provider?.authState?.account ??
        (widget.authState == null &&
                widget.provider == null &&
                widget.apiClient == null
            ? context.read<AccountController?>()
            : null);
    _cache =
        widget.cache ??
        widget.provider?.cache ??
        KoleksiCache(
          accountScope: account == null
              ? null
              : () {
                  final userId = account.profile?.userId;
                  if (userId == null) return null;
                  return _cacheAccount(account, userId);
                },
        );
    if (widget.apiClient != null) {
      _apiClient = widget.apiClient!;
    } else if (widget.provider != null) {
      _apiClient = widget.provider!.apiClient;
    } else {
      _apiClient = KoleksiApiClient(
        session: account?.api.session,
        tokenProvider: () => _authState.token,
      );
      _ownsClient = true;
    }

    if (widget.authState != null) {
      _authState = widget.authState!;
    } else if (widget.provider?.authState != null) {
      _authState = widget.provider!.authState!;
    } else {
      _authState = KoleksiAuthState(
        apiClient: _apiClient,
        cache: _cache,
        account: account,
      );
      _ownsAuthState = true;
    }

    if (widget.provider != null) {
      _provider = widget.provider!;
    } else {
      _provider = KoleksiProvider(
        apiClient: _apiClient,
        cache: _cache,
        authState: _authState,
      );
      _ownsProvider = true;
    }

    _accountUserId = _authState.account?.profile?.userId;
    _authState.addListener(_handleAuthChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initSession();
      }
    });
  }

  void _handleStateChange() {
    if (mounted) {
      setState(() {});
    }
  }

  String _cacheAccount(AccountController account, int userId) =>
      '${account.api.session.baseUrl}:$userId';

  void _handleAuthChange() {
    if (!mounted) return;
    final account = _authState.account;
    final userId = account?.profile?.userId;
    final previous = _accountUserId;
    if (previous != userId && account != null) {
      _accountUserId = userId;
      if (previous != null) {
        _cache.clearKoleksi(
          accountScopeOverride: _cacheAccount(account, previous),
        );
      }
      _provider.clearKoleksiState();
      if (userId != null) _provider.loadKoleksi();
    }
    _handleStateChange();
  }

  Future<void> _initSession() async {
    if (!_authState.isInitialized) {
      await _authState.restoreSession();
    }
    if (!mounted) return;
    if (_authState.isAuthenticated &&
        _provider.koleksiStatus == KoleksiLoadStatus.idle) {
      await _provider.loadKoleksi();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleStateChange);
    _tabController.dispose();
    _authState.removeListener(_handleAuthChange);
    if (_ownsProvider) _provider.dispose();
    if (_ownsAuthState) _authState.dispose();
    if (_ownsClient) _apiClient.close();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _ensureAuthenticatedDialog() async {
    if (_authState.isAuthenticated) {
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
                  authState: _authState,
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
      if (_authState.account == null) await _provider.loadKoleksi();
      return true;
    }
    return false;
  }

  Future<void> _openCreateTanaman({Spesies? fromSpesies}) async {
    final ready = await _ensureAuthenticatedDialog();
    if (!ready || !mounted) return;

    final created = await Navigator.of(context).push<Tanaman>(
      buildKoleksiRoute(TanamanFormScreen(initialSpesies: fromSpesies)),
    );
    if (created == null || !mounted) return;

    final saved = await _provider.createTanaman(created);
    if (!mounted) return;
    if (saved == null) {
      _showSnackBar(
        _provider.koleksiError ?? 'Gagal menambahkan tanaman ke koleksi.',
      );
      return;
    }
    if (fromSpesies != null) {
      _tabController.animateTo(0);
    }
    _showSnackBar('${saved.namaPanggilan} ditambahkan ke koleksi.');
  }

  Future<Tanaman?> _openEditTanaman(Tanaman current) async {
    final updated = await Navigator.of(context).push<Tanaman>(
      buildKoleksiRoute(TanamanFormScreen(existingTanaman: current)),
    );
    if (updated == null || !mounted) return null;

    final saved = await _provider.updateTanaman(current.id, updated);
    if (!mounted) return null;
    if (saved == null) {
      _showSnackBar(
        _provider.koleksiError ?? 'Gagal memperbarui info tanaman.',
      );
      return null;
    }
    _showSnackBar('Info ${saved.namaPanggilan} berhasil diperbarui.');
    return saved;
  }

  Future<bool> _handleDeleteTanaman(Tanaman target) async {
    final ok = await _provider.deleteTanaman(target.id);
    if (!mounted) return ok;
    if (ok) {
      _showSnackBar('${target.namaPanggilan} dihapus dari koleksi.');
    } else {
      _showSnackBar(_provider.koleksiError ?? 'Gagal menghapus tanaman.');
    }
    return ok;
  }

  Future<void> _confirmQuickDelete(Tanaman tanaman) async {
    final confirmed = await showDeleteTanamanDialog(
      context,
      tanaman.namaPanggilan,
    );
    if (confirmed && mounted) {
      await _handleDeleteTanaman(tanaman);
    }
  }

  Future<Tanaman?> _openJournalModule(Tanaman tanaman) async {
    var changed = false;
    await Navigator.of(context).push<void>(
      buildKoleksiRoute(
        _plantSessionPage(
          Scaffold(
            appBar: AppBar(
              title: Text(tanaman.namaPanggilan),
              backgroundColor: KoleksiColors.surface,
              foregroundColor: KoleksiColors.leaf,
              elevation: 0,
            ),
            body: JournalPage(
              account: _authState.account,
              plantId: tanaman.id,
              onEntriesChanged: () => changed = true,
            ),
          ),
        ),
      ),
    );
    if (!changed || !mounted || !_authState.isAuthenticated) return null;
    await _provider.loadKoleksi();
    if (!mounted || !_authState.isAuthenticated) return null;
    try {
      return await _apiClient.fetchTanamanDetail(
        tanaman.id,
        token: _authState.token,
      );
    } on KoleksiApiException {
      return null;
    }
  }

  Widget _plantSessionPage(Widget page) {
    final userId = _authState.account?.profile?.userId;
    if (userId == null) return page;
    return ListenableBuilder(
      listenable: _authState,
      child: page,
      builder: (context, child) {
        if (userId == _authState.account?.profile?.userId) return child!;
        return Scaffold(
          appBar: AppBar(title: const Text('Koleksi')),
          body: const Center(child: Text('Silakan masuk kembali.')),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant KoleksiPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && _authState.isAuthenticated) {
      _provider.loadKoleksi();
    }
  }

  void _openCatalogFromTanaman(Tanaman tanaman) {
    final spesiesId = tanaman.spesiesId;
    if (spesiesId == null) return;

    final initialMatch =
        _provider.katalog.where((s) => s.id == spesiesId).firstOrNull ??
        Spesies(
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

  Future<void> _openTanamanDetail(Tanaman tanaman) async {
    await Navigator.of(context).push<bool>(
      buildKoleksiRoute(
        _plantSessionPage(
          TanamanDetailScreen(
            tanaman: tanaman,
            onEdit: _openEditTanaman,
            onDelete: _handleDeleteTanaman,
            onOpenCatalog: tanaman.spesiesId == null
                ? null
                : () => _openCatalogFromTanaman(tanaman),
            onOpenJournal: _openJournalModule,
          ),
        ),
      ),
    );
  }

  void _openKatalogDetail(Spesies spesies) {
    Navigator.of(context).push<void>(
      buildKoleksiRoute(
        KatalogDetailScreen(
          spesies: spesies,
          detailLoader: _provider.fetchKatalogDetail,
          onAddSpesies: (selected) {
            Navigator.of(context).pop();
            _openCreateTanaman(fromSpesies: selected);
          },
        ),
      ),
    );
  }

  void _showQuickActions(Tanaman tanaman) {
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
    try {
      await _authState.logout();
      if (!mounted) return;
      if (_authState.account == null) _provider.clearKoleksiState();
      _showSnackBar('Berhasil keluar dari akun Floranity.');
    } on AccountApiException catch (error) {
      if (mounted) _showSnackBar(error.message);
    }
  }

  Widget _buildAccountBanner() {
    final username = _authState.username;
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
            onPressed: _authState.isBusy ? null : _handleLogout,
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
    if (!_authState.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: KoleksiColors.leaf),
      );
    }

    if (!_authState.isAuthenticated) {
      return KoleksiAuthCard(
        authState: _authState,
        onLoginSuccess: () async {
          if (_authState.account == null) await _provider.loadKoleksi();
          if (mounted) {
            _showSnackBar('Berhasil masuk. Koleksi dimuat.');
          }
        },
        onExploreCatalog: () => _tabController.animateTo(1),
      );
    }

    return KoleksiTab(
      headerBanner: _buildAccountBanner(),
      onSelectTanaman: _openTanamanDetail,
      onLongPressTanaman: _showQuickActions,
      onExploreCatalog: () => _tabController.animateTo(1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _tabController.index == 0 && _authState.isAuthenticated;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KoleksiAuthState>.value(value: _authState),
        ChangeNotifierProvider<KoleksiProvider>.value(value: _provider),
      ],
      child: Scaffold(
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
                  KatalogTab(onSelectSpesies: _openKatalogDetail),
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
      ),
    );
  }
}
