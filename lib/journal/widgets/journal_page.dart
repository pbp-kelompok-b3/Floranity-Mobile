import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_route.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../journal_api.dart';
import '../models/journal_data.dart';
import '../theme/journal_style.dart';
import 'journal_entry_card.dart';
import 'journal_form.dart';

class JournalPage extends StatelessWidget {
  const JournalPage({
    super.key,
    this.account,
    this.plantId,
    this.active = true,
    this.createRequest = 0,
    this.onOpenAccount,
    this.onEntriesChanged,
  });

  final AccountController? account;
  final int? plantId;
  final bool active;
  final int createRequest;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onEntriesChanged;

  @override
  Widget build(BuildContext context) {
    if (account case final controller?) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _buildView(context, controller),
      );
    }
    return _buildView(context, context.watch<AccountController>());
  }

  Widget _buildView(BuildContext context, AccountController controller) {
    final userId = controller.profile?.userId;
    if (userId == null) {
      return DecoratedBox(
        decoration: JournalStyle.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: KoleksiStateCard(
                  icon: Icons.lock_outline,
                  message:
                      'Masuk untuk melihat dan menambahkan catatan jurnal.',
                  actionLabel: 'Masuk',
                  onAction:
                      onOpenAccount ?? () => _openAccount(context, controller),
                  primaryAction: true,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final session = controller.api.session;
    return _JournalView(
      key: ValueKey((session, session.revision, userId, plantId)),
      session: session,
      plantId: plantId,
      active: active,
      createRequest: createRequest,
      onEntriesChanged: onEntriesChanged,
    );
  }

  void _openAccount(BuildContext context, AccountController controller) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: controller,
          child: Scaffold(
            appBar: AppBar(title: const Text('Akun')),
            body: const AkunPage(),
          ),
        ),
      ),
    );
  }
}

class _JournalView extends StatefulWidget {
  const _JournalView({
    super.key,
    required this.session,
    required this.plantId,
    required this.active,
    required this.createRequest,
    this.onEntriesChanged,
  });

  final int createRequest;
  final DjangoSession session;
  final int? plantId;
  final bool active;
  final VoidCallback? onEntriesChanged;

  @override
  State<_JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<_JournalView> {
  late final _api = JournalApi(widget.session);
  late final _collection = KoleksiApiClient(widget.session);

  final _search = TextEditingController();
  String? _activity;
  String? _health;
  int? _plantId;
  String? _error;
  String? _pendingDelete;
  bool _busy = false;
  bool _refreshPending = false;
  bool _formOpen = false;
  bool _openFormAfterRefresh = false;
  bool _filteredResults = false;
  List<JournalEntry> _logs = [];
  List<Tanaman> _plants = [];
  JournalChoices _choices = const JournalChoices();

  Tanaman? get _scopedPlant =>
      _plants.where((plant) => plant.id == widget.plantId).firstOrNull;

  bool get _canCreate =>
      !_busy &&
      _choices.activities.isNotEmpty &&
      (widget.plantId == null || _scopedPlant != null);

  @override
  void initState() {
    super.initState();
    if (widget.active) _refresh();
  }

  @override
  void didUpdateWidget(covariant _JournalView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active) _openFormAfterRefresh = false;
    if (widget.active && widget.createRequest != oldWidget.createRequest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRequestedForm());
    } else if (widget.active && !oldWidget.active) {
      _refresh();
    }
  }

  Future<void> _openRequestedForm() async {
    if (!mounted || !widget.active) return;
    _openFormAfterRefresh = true;
    await _refresh();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = journalError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (_refreshPending) {
          _refreshPending = false;
          if (widget.active) await _refresh();
        }
      }
    }
  }

  Future<void> _refresh() async {
    if (_busy) {
      _refreshPending = true;
      return;
    }
    await _run(() async {
      try {
        await _loadFormOptions();
      } finally {
        if (mounted) await _loadEntries();
      }
    });
    if (!mounted || !widget.active || !_openFormAfterRefresh) return;
    _openFormAfterRefresh = false;
    if (_canCreate && _error == null) {
      await _edit();
    } else if (_error == null) {
      _notice('Pilihan aktivitas belum tersedia. Muat ulang jurnal.');
    }
  }

  Future<void> _loadFormOptions() async {
    final choices = await _api.choices();
    if (!mounted) return;
    final plants = await _collection.fetchKoleksi();
    if (!mounted) return;

    setState(() {
      _choices = choices;
      _plants = plants;
      if (!plants.any((plant) => plant.id == _plantId)) _plantId = null;
      if (!choices.activities.any((choice) => choice.value == _activity)) {
        _activity = null;
      }
      if (!choices.healthStatuses.any((choice) => choice.value == _health)) {
        _health = null;
      }
    });
  }

  Future<void> _loadEntries() async {
    final search = _search.text.trim();
    final activity = _activity;
    final health = _health;
    final plant = widget.plantId ?? _plantId;
    final logs = await _api.logs({
      if (search.isNotEmpty) 'q': search,
      'activity': ?activity,
      'health_status': ?health,
      if (plant != null) 'plant': plant.toString(),
    });
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _filteredResults =
          search.isNotEmpty ||
          activity != null ||
          health != null ||
          _plantId != null;
      if (!_logs.any((log) => log.id == _pendingDelete)) _pendingDelete = null;
    });
  }

  void _applyFilters() {
    FocusManager.instance.primaryFocus?.unfocus();
    _run(_loadEntries);
  }

  void _resetFilters() {
    _search.clear();
    _plantId = null;
    _activity = null;
    _health = null;
    _applyFilters();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([JournalEntry? log]) async {
    if (_busy || _formOpen) return;
    _formOpen = true;
    final saved = await Navigator.of(context).push<bool>(
      buildKoleksiRoute(
        JournalForm(
          api: _api,
          choices: _choices,
          plants: _plants,
          log: log,
          initialPlant: log == null ? _scopedPlant : null,
        ),
      ),
    );
    if (!mounted) return;
    _formOpen = false;
    if (saved != true) return;
    widget.onEntriesChanged?.call();
    _notice(log == null ? 'Catatan ditambahkan.' : 'Perubahan disimpan.');
    await _run(_loadEntries);
  }

  Future<void> _delete(String id) => _run(() async {
    await _api.delete(id);
    if (!mounted) return;
    widget.onEntriesChanged?.call();
    setState(() {
      _logs = _logs.where((entry) => entry.id != id).toList();
      _pendingDelete = null;
    });
    _notice('Catatan dihapus.');
  });

  Widget _filter<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> change,
  ) {
    // DropdownButton treats a null item as a hint, so use a separate reset item.
    return DropdownButton<(T?,)>(
      isExpanded: true,
      value: (value,),
      items: [
        DropdownMenuItem(value: (null,), child: Text(label)),
        for (final item in items)
          DropdownMenuItem(value: (item.value,), child: item.child),
      ],
      onChanged: _busy
          ? null
          : (selected) {
              change(selected?.$1);
              _applyFilters();
            },
    );
  }

  Widget _errorText(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        _error!,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: JournalStyle.theme(context),
    child: DecoratedBox(
      decoration: JournalStyle.background,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Builder(builder: _content),
          ),
        ),
        floatingActionButton: widget.active && _canCreate
            ? FloatingActionButton.extended(
                heroTag: null,
                onPressed: _edit,
                backgroundColor: JournalStyle.leaf,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: const Text('Tambah catatan'),
              )
            : null,
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final controls = <Widget>[
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _search,
        builder: (context, value, _) => TextField(
          controller: _search,
          enabled: !_busy,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _applyFilters(),
          decoration: InputDecoration(
            labelText: 'Cari catatan',
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: _busy
                        ? null
                        : () {
                            _search.clear();
                            _applyFilters();
                          },
                    icon: const Icon(Icons.close),
                  ),
                IconButton(
                  tooltip: 'Cari',
                  onPressed: _busy ? null : _applyFilters,
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: JournalStyle.line),
        ),
        child: ExpansionTile(
          key: const PageStorageKey<String>('journal-filters'),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const Icon(Icons.tune_outlined),
          title: const Text('Filter catatan'),
          subtitle: _filteredResults
              ? const Text('Filter pencarian aktif')
              : null,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          children: [
            if (widget.plantId == null)
              _filter('Semua tanaman', _plantId, [
                for (final plant in _plants)
                  DropdownMenuItem(
                    value: plant.id,
                    child: Text(plant.namaPanggilan),
                  ),
              ], (value) => _plantId = value),
            _filter(
              'Semua aktivitas',
              _activity,
              journalOptions(_choices.activities),
              (value) => _activity = value,
            ),
            _filter(
              'Semua kondisi',
              _health,
              journalOptions(_choices.healthStatuses),
              (value) => _health = value,
            ),
            TextButton(
              onPressed: _busy ? null : _resetFilters,
              child: const Text('Atur ulang pencarian dan filter'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (_busy) const LinearProgressIndicator(semanticsLabel: 'Memuat jurnal'),
      if (_error != null) ...[
        _errorText(context),
        OutlinedButton(
          onPressed: _busy ? null : _refresh,
          child: const Text('Coba lagi'),
        ),
      ],
      if (!_busy && _error == null && _logs.isEmpty)
        Container(
          decoration: JournalStyle.panel(JournalStyle.soft),
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.eco_outlined, color: JournalStyle.leaf),
              const SizedBox(height: 8),
              Text(
                _filteredResults
                    ? 'Tidak ada catatan yang cocok.'
                    : 'Belum ada catatan jurnal.',
                textAlign: TextAlign.center,
              ),
              if (_filteredResults)
                TextButton(
                  onPressed: _resetFilters,
                  child: const Text('Atur ulang filter'),
                ),
            ],
          ),
        ),
    ];
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 16, 16, _canCreate ? 100 : 24),
        itemCount: _logs.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: controls,
            );
          }
          final log = _logs[index - 1];
          return JournalEntryCard(
            key: ValueKey(log.id),
            entry: log,
            photoUri: _api.photoUri,
            confirmingDelete: _pendingDelete == log.id,
            onEdit: _busy ? null : () => _edit(log),
            onDeleteRequested: _busy
                ? null
                : () => setState(() => _pendingDelete = log.id),
            onCancelDelete: _busy
                ? null
                : () => setState(() => _pendingDelete = null),
            onConfirmDelete: _busy ? null : () => _delete(log.id),
          );
        },
      ),
    );
  }
}
