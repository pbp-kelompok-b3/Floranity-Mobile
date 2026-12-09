import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_route.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';

/// Halaman utama modul Koleksi & Katalog dengan 2 tab: Koleksi Saya dan Katalog Spesies.
class KoleksiPage extends StatefulWidget {
  const KoleksiPage({
    super.key,
    this.account,
    this.apiClient,
    this.cache,
    this.provider,
    this.active = true,
    this.onOpenAccount,
  });

  final AccountController? account;
  final KoleksiApiClient? apiClient;
  final KoleksiCache? cache;
  final KoleksiProvider? provider;
  final bool active;
  final VoidCallback? onOpenAccount;

  @override
  KoleksiPageState createState() => KoleksiPageState();
}

class KoleksiPageState extends State<KoleksiPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final AccountController _account;
  late final KoleksiCache _cache;
  late final KoleksiApiClient _apiClient;
  late final KoleksiProvider _provider;

  bool _ownsAccount = false;
  bool _ownsProvider = false;
  int? _accountUserId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleStateChange);

    final resolvedAccount =
        widget.account ??
        widget.provider?.account ??
        context.read<AccountController?>();
    if (resolvedAccount != null) {
      _account = resolvedAccount;
    } else {
      _account = AccountController(AccountApi(DjangoSession()));
      _ownsAccount = true;
    }

    _cache =
        widget.cache ??
        widget.provider?.cache ??
        KoleksiCache(
          accountScope: () {
            final userId = _account.profile?.userId;
            return userId == null ? null : _cacheAccount(userId);
          },
        );

    _apiClient =
        widget.apiClient ??
        widget.provider?.apiClient ??
        KoleksiApiClient(_account.api.session);

    if (widget.provider != null) {
      _provider = widget.provider!;
    } else {
      _provider = KoleksiProvider(
        apiClient: _apiClient,
        cache: _cache,
        account: _account,
      );
      _ownsProvider = true;
    }

    _accountUserId = _account.profile?.userId;
    _account.addListener(_handleAuthChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _account.profile != null &&
          _provider.koleksiStatus == KoleksiLoadStatus.idle) {
        _provider.loadKoleksi();
      }
    });
  }

  void _handleStateChange() {
    if (mounted) {
      setState(() {});
    }
  }

  String _cacheAccount(int userId) => '${_account.api.session.baseUrl}:$userId';

  void _handleAuthChange() {
    if (!mounted) return;
    final userId = _account.profile?.userId;
    final previous = _accountUserId;
    if (previous != userId) {
      _accountUserId = userId;
      if (previous != null) {
        _cache.clearKoleksi(accountScopeOverride: _cacheAccount(previous));
      }
      _provider.clearKoleksiState();
      if (userId != null) {
        _provider.loadKoleksi();
      }
    }
    _handleStateChange();
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleStateChange);
    _tabController.dispose();
    _account.removeListener(_handleAuthChange);
    if (_ownsProvider) _provider.dispose();
    if (_ownsAccount) _account.dispose();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _openAuthScreen() async {
    if (_account.profile != null) {
      return true;
    }
    final loggedIn = await Navigator.of(context)
        .push<bool>(buildKoleksiRoute(_KoleksiAuthScreen(account: _account)));
    return (loggedIn == true || _account.profile != null) && mounted;
  }

  void showCollection() => _tabController.animateTo(0);

  void openCatalog() => _tabController.animateTo(1);

  Future<void> addPlant() {
    showCollection();
    return _openCreateTanaman();
  }

  Future<void> _openCreateTanaman({Spesies? fromSpesies}) async {
    final ready = await _openAuthScreen();
    if (!ready || !mounted) return;

    final created = await Navigator.of(context).push<Tanaman>(
      buildKoleksiRoute(
        TanamanFormScreen(
          initialSpesies: fromSpesies,
          onSave: (draft) async =>
              await _provider.createTanaman(draft) ??
              (throw KoleksiApiException(
                _provider.koleksiError ??
                    'Gagal menambahkan tanaman ke koleksi.',
              )),
        ),
      ),
    );
    if (created == null || !mounted) return;
    if (fromSpesies != null) {
      _tabController.animateTo(0);
    }
    _showSnackBar('${created.namaPanggilan} ditambahkan ke koleksi.');
  }

  Future<Tanaman?> _openEditTanaman(Tanaman current) async {
    if (current.id <= 0) {
      _showSnackBar('Tanaman sedang disimpan ke server, tunggu sebentar.');
      return null;
    }
    final saved = await Navigator.of(context).push<Tanaman>(
      buildKoleksiRoute(
        TanamanFormScreen(
          existingTanaman: current,
          onSave: (draft) async =>
              await _provider.updateTanaman(current.id, draft) ??
              (throw KoleksiApiException(
                _provider.koleksiError ?? 'Gagal memperbarui info tanaman.',
              )),
        ),
      ),
    );
    if (!mounted || saved == null) return null;
    _showSnackBar('Info ${saved.namaPanggilan} berhasil diperbarui.');
    return saved;
  }

  Future<bool> _handleDeleteTanaman(Tanaman target) async {
    if (target.id <= 0) {
      _showSnackBar('Tanaman sedang disimpan ke server, tunggu sebentar.');
      return false;
    }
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
    if (tanaman.id <= 0) {
      _showSnackBar('Tanaman sedang disimpan ke server, tunggu sebentar.');
      return;
    }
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
              account: _account,
              plantId: tanaman.id,
              onEntriesChanged: () => changed = true,
            ),
          ),
        ),
      ),
    );
    if (!changed || !mounted || _account.profile == null) return null;
    await _provider.loadKoleksi();
    if (!mounted || _account.profile == null) return null;
    try {
      return await _apiClient.fetchTanamanDetail(tanaman.id);
    } on KoleksiApiException {
      return null;
    }
  }

  Widget _plantSessionPage(Widget page) {
    final userId = _account.profile?.userId;
    if (userId == null) return page;
    return ListenableBuilder(
      listenable: _account,
      child: page,
      builder: (context, child) {
        if (userId == _account.profile?.userId) return child!;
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
    if (widget.active && !oldWidget.active && _account.profile != null) {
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
    if (tanaman.id <= 0) {
      _showSnackBar('Tanaman sedang disimpan ke server, tunggu sebentar.');
      return;
    }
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
      await _account.logout();
      if (mounted) {
        _showSnackBar('Berhasil keluar dari akun Floranity.');
      }
    } on AccountApiException catch (error) {
      if (mounted) {
        _showSnackBar(error.message);
      }
    }
  }

  Widget _buildAccountBanner() {
    final profile = _account.profile;
    final username = profile?.username?.trim();
    final displayName = (username != null && username.isNotEmpty)
        ? '@$username'
        : (profile?.displayName.trim().isNotEmpty == true
              ? profile!.displayName
              : 'Akun Floranity');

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
            onPressed: _account.busy ? null : _handleLogout,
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
    if (_account.profile == null) {
      return _KoleksiGuestCard(
        sessionNotice: _account.sessionNotice,
        onSignIn: widget.onOpenAccount ?? _openAuthScreen,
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
    final canCreate = _tabController.index == 0 && _account.profile != null;

    return ChangeNotifierProvider<KoleksiProvider>.value(
      value: _provider,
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
                heroTag: null,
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

class _KoleksiGuestCard extends StatelessWidget {
  const _KoleksiGuestCard({
    required this.onSignIn,
    required this.onExploreCatalog,
    this.sessionNotice,
  });

  final String? sessionNotice;
  final VoidCallback onSignIn;
  final VoidCallback onExploreCatalog;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: KoleksiColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KoleksiColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        Icons.yard_outlined,
                        color: KoleksiColors.leaf,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Masuk untuk kelola koleksimu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: KoleksiColors.leaf,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Masuk dengan akun Floranity untuk menyimpan, mengubah, dan merawat daftar tanaman pribadimu. Katalog Spesies tetap dapat dijelajahi tanpa login.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: KoleksiColors.muted,
                  ),
                ),
                if (sessionNotice != null && sessionNotice!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: KoleksiColors.danger),
                    ),
                    child: Text(
                      sessionNotice!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: KoleksiColors.danger,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onSignIn,
                  style: FilledButton.styleFrom(
                    backgroundColor: KoleksiColors.leaf,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Masuk'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onExploreCatalog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: KoleksiColors.leaf,
                    side: const BorderSide(color: KoleksiColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Jelajahi Katalog Spesies'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KoleksiAuthScreen extends StatefulWidget {
  const _KoleksiAuthScreen({required this.account});

  final AccountController account;

  @override
  State<_KoleksiAuthScreen> createState() => _KoleksiAuthScreenState();
}

class _KoleksiAuthScreenState extends State<_KoleksiAuthScreen> {
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    widget.account.addListener(_handleAccountChange);
  }

  @override
  void dispose() {
    widget.account.removeListener(_handleAccountChange);
    super.dispose();
  }

  void _handleAccountChange() {
    if (!_popped && mounted && widget.account.profile != null) {
      _popped = true;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KoleksiColors.paper,
      appBar: AppBar(
        title: const Text('Masuk'),
        backgroundColor: KoleksiColors.surface,
        foregroundColor: KoleksiColors.leaf,
        elevation: 0,
      ),
      body: AuthScreen(account: widget.account),
    );
  }
}
