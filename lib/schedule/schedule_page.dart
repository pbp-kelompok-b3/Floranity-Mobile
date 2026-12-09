import 'dart:async';

import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../akun/account_controller.dart';
import '../journal/theme/journal_style.dart';
import 'schedule_api.dart';
import 'schedule_location.dart';
import 'widgets/schedule_calendar.dart';

class SchedulePage extends StatelessWidget {
  const SchedulePage({
    super.key,
    this.active = true,
    required this.onOpenAccount,
    required this.onOpenCollection,
    this.now,
  });
  final bool active;
  final VoidCallback onOpenAccount, onOpenCollection;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountController>();
    if (account.profile == null) {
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
                  message: 'Masuk untuk melihat jadwal penyiraman.',
                  actionLabel: 'Masuk',
                  onAction: onOpenAccount,
                  primaryAction: true,
                ),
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
      preferenceKey: 'schedule.autoLocation.${account.profile!.userId}',
      now: now,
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
    this.location,
    this.preferenceKey,
  });
  final ScheduleApi api;
  final bool active;
  final VoidCallback onOpenCollection;
  final DateTime Function()? now;
  final ScheduleLocation? location;
  final String? preferenceKey;
  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView>
    with WidgetsBindingObserver {
  final _city = TextEditingController();
  final _search = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _selected = <int>{};
  List<ScheduleEntry> _entries = [];
  late DateTime _selectedDay = scheduleDay(_today);
  late final Future<void> _ready;
  bool _autoSync = false;
  bool _preferencesReady = false;
  DateTime? _lastAutoSync;
  Timer? _autoTimer;
  bool _foreground = true;
  String _status = 'active';
  String? _error, _notice;
  bool _busy = false, _pendingRefresh = false;
  bool _weatherAction = false;
  DateTime get _today => (widget.now ?? DateTime.now)();
  List<ScheduleEntry> get _filtered => _entries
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
  List<ScheduleEntry> get _visible => _filtered
      .where((entry) => DateUtils.isSameDay(entry.date, _selectedDay))
      .toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ready = _restorePreference();
    _autoTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (widget.active && _foreground && _autoSync && !_busy && _autoSyncDue) {
        _refresh();
      }
    });
    if (widget.active) _refresh();
  }

  Future<void> _restorePreference() async {
    try {
      if (widget.preferenceKey == null) return;
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(
          () => _autoSync = prefs.getBool(widget.preferenceKey!) ?? false,
        );
      }
    } catch (_) {
      /* Manual sync remains available when preferences cannot load. */
    } finally {
      if (mounted) setState(() => _preferencesReady = true);
    }
  }

  Future<void> _savePreference(bool value) async {
    if (widget.preferenceKey == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(widget.preferenceKey!, value)) {
      throw const ScheduleException(
        'Preferensi lokasi belum tersimpan. Coba lagi.',
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed && widget.active) _refresh();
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
    WidgetsBinding.instance.removeObserver(this);
    _autoTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final entries = await widget.api.load();
    if (mounted) {
      setState(() {
        _entries = entries;
        _selected.clear();
        final start = scheduleDay(_today);
        final end = DateTime(start.year, start.month, start.day + 6);
        if (_selectedDay.isBefore(start) || _selectedDay.isAfter(end)) {
          _selectedDay = start;
        }
      });
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool weatherAction = false,
  }) async {
    if (!mounted || _busy) return;
    setState(() {
      _busy = true;
      _weatherAction = weatherAction;
      _error = null;
      _notice = null;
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

  Future<void> _refresh({bool forceLocation = false}) async {
    await _ready;
    if (!mounted || !widget.active || !_foreground) return;
    if (_busy) {
      _pendingRefresh = true;
      return;
    }
    await _run(() async {
      if (_autoSync && (forceLocation || _autoSyncDue)) {
        try {
          await _syncLocation();
        } catch (error) {
          if (mounted) setState(() => _error = scheduleError(error));
        }
      }
      if (mounted && widget.active && _foreground) await _load();
    });
  }

  bool get _autoSyncDue =>
      _lastAutoSync == null ||
      _today.isBefore(_lastAutoSync!) ||
      _today.difference(_lastAutoSync!) >= const Duration(minutes: 15);

  Future<bool> _syncLocation({bool requestPermission = false}) async {
    _lastAutoSync = _today;
    final coordinates = await (widget.location ?? ScheduleLocation()).current(
      requestPermission: requestPermission,
    );
    if (!mounted || !widget.active || !_foreground) return false;
    final message = await widget.api.synchronize(
      '',
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
    );
    if (!mounted) return false;
    setState(() {
      _notice = message;
      _lastAutoSync = _today;
    });
    return true;
  }

  Future<void> _setAutoSync(bool enabled) async {
    await _ready;
    if (!mounted) return;
    await _run(() async {
      if (enabled && !await _syncLocation(requestPermission: true)) return;
      await _savePreference(enabled);
      if (!mounted) return;
      setState(() => _autoSync = enabled);
      if (enabled) await _load();
    }, weatherAction: true);
  }

  Future<void> _synchronize() async {
    await _ready;
    if (!mounted) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _run(() async {
      await _savePreference(false);
      if (!mounted) return;
      setState(() => _autoSync = false);
      final message = await widget.api.synchronize(_city.text);
      if (!mounted) return;
      setState(() => _notice = message);
      await _load();
    }, weatherAction: true);
  }

  Future<void> _apply(String action, List<int> ids) async {
    if (!mounted || _busy || ids.isEmpty) return;
    if (action == 'complete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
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
    var canUndoArchive = false;
    await _run(() async {
      final result = await widget.api.apply(action, ids);
      if (!mounted) return;
      setState(
        () => _notice =
            '${result.updated} jadwal diperbarui.'
            '${result.future > 0 ? ' ${result.future} jadwal mendatang belum dapat diselesaikan.' : ''}',
      );
      canUndoArchive = action == 'dismiss' && result.updated > 0;
      await _load();
    });
    // Present undo only once the mutation/reload has released the busy lock.
    if (mounted && canUndoArchive) {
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
  }

  void _filter(VoidCallback change) => setState(() {
    change();
    _selected.clear();
  });

  Widget _panel(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: JournalStyle.line),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
  Widget _message(String message, {bool error = false}) => Semantics(
    liveRegion: true,
    child: Column(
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
        if (error && !_weatherAction)
          TextButton(
            onPressed: _busy ? null : () => _refresh(forceLocation: true),
            child: const Text('Coba lagi'),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final chosen = visible.where((e) => _selected.contains(e.id)).toList();
    final planned = chosen
        .where((e) => e.status == ScheduleStatus.planned)
        .map((e) => e.id)
        .toList();
    final due = chosen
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
          onRefresh: () => _refresh(forceLocation: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_busy && !_weatherAction)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: LinearProgressIndicator(
                            semanticsLabel: 'Memuat jadwal',
                          ),
                        ),
                      if (!_weatherAction && _notice != null)
                        _panel(_message(_notice!)),
                      if (!_weatherAction && _error != null)
                        _panel(_message(_error!, error: true)),
                      _panel(
                        ScheduleCalendar(
                          today: _today,
                          selected: _selectedDay,
                          entries: _filtered,
                          enabled: !_busy,
                          onSelected: (date) =>
                              _filter(() => _selectedDay = date),
                        ),
                      ),
                      _panel(
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          leading: const Icon(Icons.tune_outlined),
                          title: const Text('Filter dan tindakan'),
                          subtitle: _selected.isEmpty
                              ? null
                              : Text('${_selected.length} jadwal dipilih'),
                          children: [
                            TextField(
                              key: const ValueKey('schedule-search'),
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
                            DropdownButtonFormField<String>(
                              key: ValueKey(_status),
                              initialValue: _status,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                              ),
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
                                    : () => _filter(() {
                                        _search.clear();
                                        _status = 'active';
                                        _selectedDay = scheduleDay(_today);
                                      }),
                                child: const Text('Atur ulang filter'),
                              ),
                            ),
                            if (visible.isNotEmpty) ...[
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  visible.length > 100
                                      ? 'Pilih 100 jadwal pertama'
                                      : 'Pilih semua (${visible.length})',
                                ),
                                value: visible
                                    .take(100)
                                    .every(
                                      (entry) => _selected.contains(entry.id),
                                    ),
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
                                runSpacing: 8,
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
                                        : () => _apply('dismiss', planned),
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
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatFullDate(_selectedDay),
                              style: const TextStyle(
                                fontSize: 18,
                                color: JournalStyle.leaf,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _filter(
                                    () => _selectedDay = scheduleDay(_today),
                                  ),
                            child: const Text('Hari ini'),
                          ),
                        ],
                      ),
                      Text(
                        '${visible.length} jadwal',
                        style: const TextStyle(color: JournalStyle.muted),
                      ),
                      const SizedBox(height: 12),
                      if (!_busy &&
                          visible.isEmpty &&
                          (_error == null || _weatherAction))
                        _panel(
                          Column(
                            children: [
                              const Icon(
                                Icons.event_available_outlined,
                                size: 32,
                                color: JournalStyle.olive,
                              ),
                              const SizedBox(height: 8),
                              const Text('Tidak ada jadwal pada tanggal ini.'),
                              const Text(
                                'Pilih tanggal bertitik atau sinkronkan koleksimu.',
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
                      _weatherPanel(),
                      const Text(
                        'Periksa kelembapan media tanam sebelum menyiram.',
                        style: TextStyle(
                          fontSize: 12,
                          color: JournalStyle.muted,
                        ),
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

  Widget _weatherPanel() => _panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pengaturan cuaca',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: JournalStyle.leaf,
          ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sinkronisasi lokasi otomatis'),
          subtitle: Text(
            _autoSync
                ? 'Aktif saat Jadwal dibuka · maks. setiap 15 menit'
                : 'Gunakan lokasi untuk menyesuaikan prakiraan cuaca.',
          ),
          value: _autoSync,
          onChanged: _busy || !_preferencesReady ? null : _setAutoSync,
        ),
        const Text(
          'Izin lokasi diminta saat diaktifkan. Kamu dapat mematikannya kapan saja.',
          style: TextStyle(fontSize: 12, color: JournalStyle.muted),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Gunakan kota manual'),
          children: [
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('schedule-city'),
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _city,
                    enabled: !_busy,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Kota',
                      hintText: 'Contoh: Jakarta',
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _synchronize(),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? 'Masukkan kota terlebih dahulu.'
                        : null,
                  ),
                  FilledButton.icon(
                    key: const ValueKey('schedule-sync'),
                    onPressed: _busy ? null : _synchronize,
                    icon: const Icon(Icons.sync),
                    label: const Text('Sinkronkan jadwal'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sinkronisasi kota manual mematikan lokasi otomatis.',
                    style: TextStyle(fontSize: 12, color: JournalStyle.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_weatherAction) ...[
          if (_busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Menyinkronkan jadwal',
            ),
          if (_notice != null) _message(_notice!),
          if (_error != null) _message(_error!, error: true),
        ],
      ],
    ),
  );

  Widget _entry(ScheduleEntry entry) {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
