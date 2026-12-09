import 'package:flutter/material.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:provider/provider.dart';

import '../journal_api.dart';
import '../models/journal_data.dart';
import '../theme/journal_style.dart';
import 'journal_form.dart';

class JournalPage extends StatelessWidget {
  const JournalPage({
    super.key,
    this.account,
    this.plantId,
    this.active = true,
    this.onEntriesChanged,
  });

  final AccountController? account;
  final int? plantId;
  final bool active;
  final VoidCallback? onEntriesChanged;

  @override
  Widget build(BuildContext context) {
    if (this.account case final controller?) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _buildView(controller),
      );
    }
    final account = context.watch<AccountController?>();
    if (account == null) {
      return ChangeNotifierProvider(
        create: (_) => AccountController(AccountApi(DjangoSession())),
        child: Builder(
          builder: (context) => _buildView(context.watch<AccountController>()),
        ),
      );
    }
    return _buildView(account);
  }

  Widget _buildView(AccountController account) => _JournalView(
    key: ValueKey(account.profile?.userId),
    account: account,
    plantId: plantId,
    active: active,
    onEntriesChanged: onEntriesChanged,
  );
}

class _JournalView extends StatefulWidget {
  const _JournalView({
    super.key,
    required this.account,
    required this.plantId,
    required this.active,
    this.onEntriesChanged,
  });

  final AccountController account;
  final int? plantId;
  final bool active;
  final VoidCallback? onEntriesChanged;

  @override
  State<_JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<_JournalView> {
  late final _api = JournalApi(widget.account.api.session);
  final _search = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _loginForm = GlobalKey<FormState>();
  String _activity = '';
  String _health = '';
  String _plant = '';
  String? _error;
  bool _busy = false;
  bool _reloadOnIdle = false;
  String? _pendingDelete;
  bool _filteredResults = false;
  List<JournalData> _logs = [];
  List<JournalData> _plants = [];
  JournalData _choices = {};
  JournalData? get _scopedPlant =>
      _plants.where((item) => item['id'] == widget.plantId).firstOrNull;

  bool get _canCreate =>
      !_busy &&
      _choices.isNotEmpty &&
      (widget.plantId == null || _scopedPlant != null);

  @override
  void initState() {
    super.initState();
    if (widget.active && widget.account.profile != null) _run(_load);
  }

  @override
  void didUpdateWidget(covariant _JournalView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && widget.account.profile != null) {
      _reloadOnIdle = _busy;
      if (!_busy) _run(_load);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _username.dispose();
    _password.dispose();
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
        if (_reloadOnIdle && widget.active) {
          _reloadOnIdle = false;
          await _run(_load);
        }
      }
    }
  }

  Future<void> _load() async {
    final search = _search.text.trim();
    try {
      final choices = await _api.choices();
      if (!mounted) return;
      final plants = await _api.plants();
      if (!mounted) return;
      final plant = plants.any((item) => item['id'].toString() == _plant)
          ? _plant
          : '';
      final query = {
        if (search.isNotEmpty) 'q': search,
        if (_activity.isNotEmpty) 'activity': _activity,
        if (_health.isNotEmpty) 'health_status': _health,
        if (widget.plantId != null || plant.isNotEmpty)
          'plant': widget.plantId?.toString() ?? plant,
      };
      final logs = await _api.logs(query);
      if (!mounted) return;
      setState(() {
        _plant = plant;
        _choices = choices;
        _plants = plants;
        _logs = logs;
        _filteredResults =
            query.keys.any((key) => key != 'plant') || plant.isNotEmpty;
        if (!logs.any((log) => log['id'] == _pendingDelete)) {
          _pendingDelete = null;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _logs = []);
      rethrow;
    }
  }

  Future<void> _login() async {
    if (_busy ||
        widget.account.busy ||
        _loginForm.currentState?.validate() != true) {
      return;
    }
    await _run(() async {
      await widget.account.login(_username.text, _password.text);
      if (mounted) _password.clear();
    });
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _resetFilters() {
    _search.clear();
    _plant = _activity = _health = '';
    _run(_load);
  }

  Future<void> _edit([JournalData? log]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => JournalForm(
          api: _api,
          choices: _choices,
          plants: _plants,
          log: log,
          initialPlant: log == null ? _scopedPlant : null,
        ),
      ),
    );
    if (!mounted) return;
    if (widget.account.profile == null) {
      await _run(() async {
        throw const JournalException(
          'Silakan masuk kembali untuk membuka jurnal.',
        );
      });
    } else if (saved == true) {
      widget.onEntriesChanged?.call();
      _notice(log == null ? 'Catatan ditambahkan.' : 'Perubahan disimpan.');
      await _run(_load);
    }
  }

  Future<void> _confirmDelete(String id) async {
    await _run(() async {
      await _api.delete(id);
      if (!mounted) return;
      widget.onEntriesChanged?.call();
      setState(() {
        _logs.removeWhere((item) => item['id'] == id);
        _pendingDelete = null;
      });
      _notice('Catatan dihapus.');
    });
  }

  Widget _filter(
    String label,
    String value,
    List<DropdownMenuItem<String>> items,
    ValueChanged<String> change,
  ) => DropdownButton<String>(
    isExpanded: true,
    value: value,
    items: [
      DropdownMenuItem(value: '', child: Text(label)),
      ...items,
    ],
    onChanged: _busy
        ? null
        : (selected) {
            change(selected!);
            _run(_load);
          },
  );

  Widget _signIn() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text('Jurnal tanaman', style: JournalStyle.heading),
      const SizedBox(height: 8),
      const Text('Masuk dengan akun Floranity untuk membuka jurnal tanamanmu.'),
      if (_error != null)
        _errorText()
      else if (widget.account.sessionNotice case final String notice)
        Text(notice),
      const SizedBox(height: 20),
      Form(
        key: _loginForm,
        child: Column(
          children: [
            TextFormField(
              enabled: !_busy && !widget.account.busy,
              controller: _username,
              decoration: const InputDecoration(labelText: 'Nama pengguna'),
              autofillHints: const [AutofillHints.username],
              validator: (value) =>
                  value!.trim().isEmpty ? 'Masukkan nama pengguna.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              enabled: !_busy && !widget.account.busy,
              controller: _password,
              decoration: const InputDecoration(labelText: 'Kata sandi'),
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              validator: (value) =>
                  value!.isEmpty ? 'Masukkan kata sandi.' : null,
              onFieldSubmitted: (_) => _login(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _busy || widget.account.busy ? null : _login,
        child: const Text('Masuk'),
      ),
      if (_busy) const LinearProgressIndicator(semanticsLabel: 'Memuat jurnal'),
    ],
  );

  Widget _errorText() => Padding(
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
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: _content(),
        ),
      ),
    ),
  );

  Widget _content() {
    if (widget.account.profile == null) return _signIn();
    return RefreshIndicator(
      onRefresh: () => _run(_load),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Jurnal tanaman',
                        style: JournalStyle.heading,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Catatan terbaru tampil lebih dulu.',
                      style: TextStyle(color: JournalStyle.muted),
                    ),
                  ],
                ),
              ),
              if (widget.plantId == null)
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: _busy || widget.account.busy
                      ? null
                      : () => _run(widget.account.logout),
                  icon: const Icon(Icons.logout),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _canCreate ? _edit : null,
            icon: const Icon(Icons.add),
            label: const Text('Tambah catatan'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            enabled: !_busy && !widget.account.busy,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _run(_load),
            decoration: InputDecoration(
              labelText: 'Cari catatan',
              suffixIcon: IconButton(
                tooltip: 'Cari',
                onPressed: _busy ? null : () => _run(_load),
                icon: const Icon(Icons.search),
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
                  _filter('Semua tanaman', _plant, [
                    for (final plant in _plants)
                      DropdownMenuItem(
                        value: plant['id'].toString(),
                        child: Text(plant['nama_panggilan'] as String),
                      ),
                  ], (value) => _plant = value),
                _filter(
                  'Semua aktivitas',
                  _activity,
                  journalOptions(_choices, 'activities'),
                  (value) => _activity = value,
                ),
                _filter(
                  'Semua kondisi',
                  _health,
                  journalOptions(_choices, 'health_statuses'),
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
          if (_busy)
            const LinearProgressIndicator(semanticsLabel: 'Memuat jurnal'),
          if (_error != null) ...[
            _errorText(),
            OutlinedButton(
              onPressed: _busy ? null : () => _run(_load),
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
                  ),
                  if (!_filteredResults)
                    TextButton(
                      onPressed: _canCreate ? _edit : null,
                      child: const Text('Buat catatan pertama'),
                    ),
                ],
              ),
            ),
          for (final log in _logs) _card(context, log),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, JournalData log) {
    final occurred = DateTime.parse(log['occurred_at'] as String).toLocal();
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(occurred);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(occurred),
    );
    final photo = log['photo'] as String?;
    final details = <String>[
      for (final key in ['plant_species', 'plant_type', 'health_tags', 'notes'])
        if ((log[key] as String?)?.isNotEmpty ?? false) log[key] as String,
      if (log['water_volume_ml'] != null) "${log['water_volume_ml']} mL",
      if ((log['fertilizer_type'] as String?)?.isNotEmpty ?? false)
        "Pupuk: ${log['fertilizer_type']}",
      if (log['weather_temperature_c'] != null)
        "${log['weather_temperature_c']} °C",
      if (log['weather_humidity_percent'] != null)
        "Kelembapan ${log['weather_humidity_percent']}%",
      if (log['weather_rainfall_mm'] != null)
        "Hujan ${log['weather_rainfall_mm']} mm",
    ];
    const placeholder = ColoredBox(
      color: JournalStyle.soft,
      child: Center(child: Icon(Icons.eco_outlined, color: JournalStyle.leaf)),
    );
    return Container(
      decoration: JournalStyle.panel(),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox.square(
              dimension: 64,
              child: photo == null || photo.isEmpty
                  ? placeholder
                  : Image.network(
                      _api.photoUri(photo).toString(),
                      fit: BoxFit.cover,
                      semanticLabel: "Foto ${log['plant_name']}",
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log['plant_name'] as String,
                  style: const TextStyle(
                    color: JournalStyle.leaf,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$date, $time · ${log['activity_display']}",
                  style: const TextStyle(
                    color: JournalStyle.muted,
                    fontSize: 13,
                  ),
                ),
                if (log['health_status'] != 'unknown')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: JournalStyle.soft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        child: Text(
                          log['health_status_display'] as String,
                          style: const TextStyle(color: JournalStyle.leaf),
                        ),
                      ),
                    ),
                  ),
                if (details.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(details.join('\n')),
                  ),
                if (_pendingDelete == log['id']) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: const Text('Hapus permanen catatan ini?'),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () {
                                setState(() => _pendingDelete = null);
                                _notice('Penghapusan dibatalkan.');
                              },
                        child: const Text('Urungkan'),
                      ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _confirmDelete(log['id'] as String),
                        child: const Text('Hapus permanen'),
                      ),
                    ],
                  ),
                ] else
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: _busy ? null : () => _edit(log),
                        child: const Text('Ubah'),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Opsi catatan',
                        enabled: !_busy && !widget.account.busy,
                        onSelected: (_) => setState(
                          () => _pendingDelete = log['id'] as String,
                        ),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
