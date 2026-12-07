import 'package:flutter/material.dart';

import 'journal_api.dart';
import 'journal_form.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final _api = JournalApi();
  final _search = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _loginForm = GlobalKey<FormState>();
  String _activity = '';
  String _health = '';
  String _plant = '';
  String? _error;
  bool _busy = false;
  List<JournalData> _logs = [];
  List<JournalData> _plants = [];
  JournalData _choices = {};

  @override
  void dispose() {
    _api.close();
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
        setState(() {
          _busy = false;
          if (!_api.signedIn) {
            _logs = [];
            _plants = [];
            _choices = {};
            _search.clear();
            _plant = _activity = _health = '';
          }
        });
      }
    }
  }

  Future<void> _load() async {
    final choices = await _api.choices();
    final plants = await _api.plants();
    if (!mounted) return;
    if (!plants.any((plant) => plant['id'].toString() == _plant)) _plant = '';
    final logs = await _api.logs({
      if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
      if (_activity.isNotEmpty) 'activity': _activity,
      if (_health.isNotEmpty) 'health_status': _health,
      if (_plant.isNotEmpty) 'plant': _plant,
    });
    if (mounted) {
      setState(() {
        _choices = choices;
        _plants = plants;
        _logs = logs;
      });
    }
  }

  Future<void> _login() async {
    if (!_loginForm.currentState!.validate()) return;
    await _run(() async {
      await _api.login(_username.text.trim(), _password.text);
      if (!mounted) return;
      _password.clear();
      await _load();
    });
  }

  Future<void> _edit([JournalData? log]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => JournalForm(
          api: _api,
          choices: _choices,
          plants: _plants,
          log: log,
        ),
      ),
    );
    if (mounted && (saved == true || !_api.signedIn)) await _run(_load);
  }

  Future<void> _delete(JournalData log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('Catatan untuk ${log['plant_name']} akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _run(() async {
      await _api.delete(log['id'] as String);
      if (!mounted) return;
      setState(() => _logs.removeWhere((item) => item['id'] == log['id']));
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
      Text(
        'Jurnal Perawatan',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const Text('Masuk dengan akun Floranity untuk membuka jurnal tanamanmu.'),
      if (_error != null) _errorText(),
      const SizedBox(height: 20),
      Form(
        key: _loginForm,
        child: Column(
          children: [
            TextFormField(
              enabled: !_busy,
              controller: _username,
              decoration: const InputDecoration(labelText: 'Nama pengguna'),
              autofillHints: const [AutofillHints.username],
              validator: (value) =>
                  value!.trim().isEmpty ? 'Masukkan nama pengguna.' : null,
            ),
            TextFormField(
              enabled: !_busy,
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
        onPressed: _busy ? null : _login,
        child: const Text('Masuk'),
      ),
      if (_busy) const LinearProgressIndicator(),
    ],
  );

  Widget _errorText() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      _error!,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!_api.signedIn) return _signIn();
    return RefreshIndicator(
      onRefresh: () => _run(_load),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jurnal Perawatan',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Keluar',
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await _api.logout();
                        if (!mounted) return;
                        _logs = [];
                        _plants = [];
                        _choices = {};
                        _search.clear();
                        _plant = _activity = _health = '';
                      }),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: _busy || _choices.isEmpty ? null : _edit,
            icon: const Icon(Icons.add),
            label: const Text('Tambah catatan'),
          ),
          TextField(
            controller: _search,
            enabled: !_busy,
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
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) ...[
            _errorText(),
            OutlinedButton(
              onPressed: _busy ? null : () => _run(_load),
              child: const Text('Coba lagi'),
            ),
          ],
          if (!_busy && _error == null && _logs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('Tidak ada catatan jurnal.')),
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photo != null && photo.isNotEmpty)
            Image.network(
              Uri.parse('${JournalApi.baseUrl}/').resolve(photo).toString(),
              height: 150,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ListTile(
            title: Text(log['plant_name'] as String),
            subtitle: Text(
              "$date · $time\n${log['activity_display']} · ${log['health_status_display']}",
            ),
            trailing: PopupMenuButton<String>(
              enabled: !_busy,
              onSelected: (action) =>
                  action == 'edit' ? _edit(log) : _delete(log),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
            ),
          ),
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(details.join('\n')),
            ),
        ],
      ),
    );
  }
}
