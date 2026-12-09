import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../akun/account_controller.dart';
import '../journal/theme/journal_style.dart';
import 'schedule_api.dart';

class SchedulePage extends StatelessWidget {
  const SchedulePage({
    super.key,
    this.active = true,
    required this.onOpenAccount,
    required this.onOpenCollection,
  });
  final bool active;
  final VoidCallback onOpenAccount, onOpenCollection;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountController>();
    if (account.profile == null) {
      return DecoratedBox(
        decoration: JournalStyle.background,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.lock_outline, size: 40, color: JournalStyle.leaf),
            const Text(
              'Masuk untuk melihat jadwal penyiraman.',
              textAlign: TextAlign.center,
            ),
            Center(
              child: FilledButton(
                onPressed: onOpenAccount,
                child: const Text('Masuk'),
              ),
            ),
          ],
        ),
      );
    }
    final session = account.api.session;
    return ScheduleView(
      key: ValueKey((session, session.revision, account.profile!.userId)),
      api: ScheduleApi(session),
      active: active,
      onOpenCollection: onOpenCollection,
    );
  }
}

/// Separately injectable for widget tests without a second authentication flow.
class ScheduleView extends StatefulWidget {
  const ScheduleView({
    super.key,
    required this.api,
    this.active = true,
    required this.onOpenCollection,
    this.now,
  });
  final ScheduleApi api;
  final bool active;
  final VoidCallback onOpenCollection;
  final DateTime Function()? now;
  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  final _city = TextEditingController();
  final _search = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _selected = <int>{};
  List<ScheduleEntry> _entries = [];
  int _days = 7;
  String _status = 'active';
  String? _error, _notice;
  bool _busy = false, _pendingRefresh = false;
  DateTime get _today => (widget.now ?? DateTime.now)();
  List<ScheduleEntry> get _visible => _entries
      .where(
        (e) =>
            (_status == 'all' ||
                (_status == 'active'
                    ? e.status != ScheduleStatus.dismissed
                    : e.status.name == _status)) &&
            '${e.plantName} ${e.species}'.toLowerCase().contains(
              _search.text.trim().toLowerCase(),
            ),
      )
      .toList();

  @override
  void initState() {
    super.initState();
    if (widget.active) _refresh();
  }

  @override
  void didUpdateWidget(covariant ScheduleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _refresh();
  }

  @override
  void dispose() {
    _city.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final entries = await widget.api.load(days: _days);
    if (mounted) {
      setState(() {
        _entries = entries;
        _selected.clear();
      });
    }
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
      if (mounted) setState(() => _error = scheduleError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (_pendingRefresh) {
          _pendingRefresh = false;
          if (widget.active) await _refresh();
        }
      }
    }
  }

  Future<void> _refresh() async {
    if (_busy) {
      _pendingRefresh = true;
      return;
    }
    await _run(_load);
  }

  Future<void> _synchronize() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _run(() async {
      final message = await widget.api.synchronize(_city.text);
      if (!mounted) return;
      setState(() => _notice = message);
      await _load();
    });
  }

  Future<void> _apply(String action, List<int> ids) async {
    if (_busy || ids.isEmpty) return;
    if (action == 'complete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Catat penyiraman selesai?'),
          content: Text(
            '${ids.length} jadwal akan diselesaikan dan dicatat ke jurnal. Pastikan tanaman sudah disiram. Catatan ini tidak dapat dibatalkan dari jadwal.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, sudah disiram'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await _run(() async {
      final result = await widget.api.apply(action, ids);
      if (!mounted) return;
      setState(
        () => _notice =
            '${result.updated} jadwal diperbarui.'
            '${result.future > 0 ? ' ${result.future} jadwal mendatang belum dapat diselesaikan.' : ''}',
      );
      // Archive is reversible through the same API and the archived filter.
      if (action == 'dismiss' && result.updated > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Jadwal diarsipkan.'),
            action: SnackBarAction(
              label: 'Urungkan',
              onPressed: () => _apply('restore', ids),
            ),
          ),
        );
      }
      await _load();
    });
  }

  void _filter(VoidCallback change) => setState(() {
    change();
    _selected.clear();
  });

  Widget _panel(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: JournalStyle.panel(),
    child: child,
  );
  Widget _message(String message, {bool error = false}) => Semantics(
    liveRegion: true,
    child: _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(
              color: error
                  ? Theme.of(context).colorScheme.error
                  : JournalStyle.leaf,
            ),
          ),
          if (error)
            TextButton(
              onPressed: _busy ? null : _refresh,
              child: const Text('Coba lagi'),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final chosen = visible.where((e) => _selected.contains(e.id)).toList();
    final planned = chosen
        .where((e) => e.status == ScheduleStatus.planned)
        .toList();
    final due = planned
        .where((e) => e.canComplete(_today))
        .map((e) => e.id)
        .toList();
    final archived = chosen
        .where((e) => e.status == ScheduleStatus.dismissed)
        .map((e) => e.id)
        .toList();
    return Theme(
      data: JournalStyle.theme(context),
      child: DecoratedBox(
        decoration: JournalStyle.background,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Jadwal penyiraman',
                        style: JournalStyle.heading,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Rencana perawatan koleksimu, sesuai kebutuhan tanaman dan prakiraan cuaca lokal.',
                      ),
                      const SizedBox(height: 24),
                      _panel(
                        Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Sesuaikan dengan cuaca',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: JournalStyle.leaf,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Masukkan kota lalu sinkronkan jadwal 7 hari. Jika cuaca tidak tersedia, jadwal mengikuti kebutuhan air tanaman.',
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _city,
                                enabled: !_busy,
                                maxLength: 100,
                                decoration: const InputDecoration(
                                  labelText: 'Kota',
                                  hintText: 'Contoh: Jakarta',
                                ),
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _synchronize(),
                                validator: (value) =>
                                    (value?.trim().isEmpty ?? true)
                                    ? 'Masukkan kota terlebih dahulu.'
                                    : null,
                              ),
                              FilledButton.icon(
                                onPressed: _busy ? null : _synchronize,
                                icon: const Icon(Icons.sync),
                                label: const Text('Sinkronkan jadwal'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: LinearProgressIndicator(
                            semanticsLabel: 'Memuat jadwal',
                          ),
                        ),
                      if (_notice != null) _message(_notice!),
                      if (_error != null) _message(_error!, error: true),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ScheduleStatus.values
                            .map(
                              (status) => Chip(
                                label: Text(
                                  '${_entries.where((e) => e.status == status).length} ${status.label.toLowerCase()}',
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Agenda mendatang',
                        style: TextStyle(
                          fontSize: 22,
                          color: JournalStyle.leaf,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        enabled: !_busy,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Cari tanaman',
                          hintText: 'Nama atau spesies',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (_) => _filter(() {}),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final days in [1, 3, 7])
                            ChoiceChip(
                              label: Text(
                                days == 1 ? 'Hari ini' : '$days hari',
                              ),
                              selected: _days == days,
                              onSelected: _busy
                                  ? null
                                  : (_) {
                                      _filter(() => _days = days);
                                      _refresh();
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey(_status),
                        initialValue: _status,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(
                            value: 'active',
                            child: Text('Aktif dan selesai'),
                          ),
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('Semua status'),
                          ),
                          DropdownMenuItem(
                            value: 'planned',
                            child: Text('Terjadwal'),
                          ),
                          DropdownMenuItem(
                            value: 'completed',
                            child: Text('Selesai'),
                          ),
                          DropdownMenuItem(
                            value: 'dismissed',
                            child: Text('Diarsipkan'),
                          ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => _filter(() => _status = value!),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _busy
                              ? null
                              : () {
                                  _filter(() {
                                    _search.clear();
                                    _status = 'active';
                                    _days = 7;
                                  });
                                  _refresh();
                                },
                          child: const Text('Atur ulang filter'),
                        ),
                      ),
                      if (visible.isNotEmpty)
                        _panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_selected.length} dipilih (maks. 100)',
                                semanticsLabel:
                                    '${_selected.length} jadwal dipilih',
                              ),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Pilih semua yang terlihat'),
                                value: visible
                                    .take(100)
                                    .every((e) => _selected.contains(e.id)),
                                onChanged: _busy
                                    ? null
                                    : (value) => setState(() {
                                        _selected.clear();
                                        if (value == true) {
                                          _selected.addAll(
                                            visible.take(100).map((e) => e.id),
                                          );
                                        }
                                      }),
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  FilledButton(
                                    onPressed: _busy || due.isEmpty
                                        ? null
                                        : () => _apply('complete', due),
                                    child: const Text('Selesaikan'),
                                  ),
                                  OutlinedButton(
                                    onPressed: _busy || planned.isEmpty
                                        ? null
                                        : () => _apply(
                                            'dismiss',
                                            planned.map((e) => e.id).toList(),
                                          ),
                                    child: const Text('Arsipkan'),
                                  ),
                                  OutlinedButton(
                                    onPressed: _busy || archived.isEmpty
                                        ? null
                                        : () => _apply('restore', archived),
                                    child: const Text('Pulihkan'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      if (!_busy && visible.isEmpty)
                        _panel(
                          Column(
                            children: [
                              const Icon(
                                Icons.event_available_outlined,
                                size: 40,
                                color: JournalStyle.leaf,
                              ),
                              const Text('Tidak ada jadwal yang cocok.'),
                              const Text(
                                'Ubah filter atau sinkronkan kota setelah menambahkan tanaman ke koleksi.',
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: widget.onOpenCollection,
                                child: const Text('Buka koleksi'),
                              ),
                            ],
                          ),
                        ),
                      for (final entry in visible) _entry(entry),
                      const Text(
                        'Periksa kelembapan media tanam sebelum menyiram, terutama setelah hujan.',
                        style: TextStyle(color: JournalStyle.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entry(ScheduleEntry entry) {
    final date = MaterialLocalizations.of(context).formatMediumDate(entry.date);
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            date,
            style: const TextStyle(
              color: JournalStyle.olive,
              fontWeight: FontWeight.w600,
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(entry.plantName),
            subtitle: Text(entry.species),
            value: _selected.contains(entry.id),
            onChanged:
                _busy ||
                    (!_selected.contains(entry.id) && _selected.length >= 100)
                ? null
                : (value) => setState(() {
                    if (value == true) {
                      _selected.add(entry.id);
                    } else {
                      _selected.remove(entry.id);
                    }
                  }),
          ),
          Text(
            entry.status.label,
            style: const TextStyle(
              color: JournalStyle.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(entry.recommendation),
          Wrap(
            spacing: 12,
            children: [
              if (entry.rainfall != null)
                Text('Hujan ${entry.rainfall!.toStringAsFixed(1)} mm'),
              if (entry.temperature != null)
                Text('Maks. ${entry.temperature!.toStringAsFixed(0)} °C'),
            ],
          ),
          if (entry.canComplete(_today))
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _busy ? null : () => _apply('complete', [entry.id]),
                icon: const Icon(Icons.check),
                label: const Text('Sudah disiram'),
              ),
            ),
          if (entry.status == ScheduleStatus.planned &&
              !entry.canComplete(_today))
            const Text('Dapat diselesaikan pada hari penyiraman.'),
          if (entry.status == ScheduleStatus.dismissed)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : () => _apply('restore', [entry.id]),
                child: const Text('Pulihkan jadwal'),
              ),
            ),
        ],
      ),
    );
  }
}
