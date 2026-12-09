import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../journal_api.dart';
import '../models/journal_data.dart';
import '../theme/journal_style.dart';

List<DropdownMenuItem<String>> journalOptions(
  JournalData choices,
  String key,
) => (choices[key] as List? ?? [])
    .map(
      (entry) => DropdownMenuItem<String>(
        value: entry['value'] as String,
        child: Text(entry['label'] as String),
      ),
    )
    .toList();

class JournalForm extends StatefulWidget {
  const JournalForm({
    super.key,
    required this.api,
    required this.choices,
    required this.plants,
    this.log,
    this.initialPlant,
  });

  final JournalApi api;
  final JournalData choices;
  final List<JournalData> plants;
  final JournalData? log;
  final JournalData? initialPlant;

  @override
  State<JournalForm> createState() => _JournalFormState();
}

class _JournalFormState extends State<JournalForm> {
  static const _unlinkedPlant = 0;
  final _form = GlobalKey<FormState>();
  static const _fields = {
    'plant_name': ('Nama tanaman', 150),
    'plant_species': ('Nama ilmiah', 200),
    'plant_type': ('Jenis tanaman', 100),
    'water_volume_ml': ('Volume air (mL)', 9),
    'fertilizer_type': ('Jenis pupuk', 120),
    'health_tags': ('Pengamatan (pisahkan dengan koma)', 250),
    'notes': ('Catatan', null),
  };
  late final Map<String, TextEditingController> _controllers;
  late DateTime _occurred;
  late String? _activity;
  late String _health;
  late int? _plant;
  bool _removePhoto = false;
  bool _saving = false;
  bool _confirmingDiscard = false;
  late final List<Object?> _originalDraft;

  List<Object?> get _draft => [
    for (final controller in _controllers.values) controller.text,
    _occurred,
    _activity,
    _health,
    _plant,
    _removePhoto,
  ];
  String? _error;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _controllers = {
      for (final field in _fields.keys)
        field: TextEditingController(text: log?[field]?.toString() ?? ''),
    };
    _activity = log?['activity'] as String?;
    _health = log?['health_status'] as String? ?? 'unknown';
    _plant = log?['plant'] as int?;
    if (!widget.plants.any((plant) => plant['id'] == _plant)) _plant = null;
    if (widget.initialPlant case final plant?) {
      _plant = plant['id'] as int;
      _controllers['plant_name']!.text = plant['nama_panggilan'] as String;
      _controllers['plant_species']!.text =
          plant['nama_ilmiah'] as String? ?? '';
    }
    _occurred = log == null
        ? DateTime.now()
        : DateTime.parse(log['occurred_at'] as String).toLocal();
    _originalDraft = _draft;
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _cancel() async {
    if (_saving || _confirmingDiscard) return;
    if (listEquals(_originalDraft, _draft)) {
      Navigator.pop(context);
      return;
    }

    _confirmingDiscard = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan pada catatan ini belum disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut mengedit'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _confirmingDiscard = false;
    if (discard == true) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _occurred,
      firstDate: DateTime(_occurred.year < 1900 ? _occurred.year : 1900),
      lastDate: DateTime(_occurred.year > 2100 ? _occurred.year : 2100, 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurred),
    );
    if (time == null || !mounted) return;
    setState(() {
      _occurred = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving || _form.currentState?.validate() != true) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final fields = <String, dynamic>{
        for (final entry in _controllers.entries)
          entry.key: entry.value.text.trim(),
        'occurred_at': _occurred.toUtc().toIso8601String(),
        'plant': _plant,
        'activity': _activity,
        'health_status': _health,
        if (_removePhoto) 'remove_photo': true,
      };
      final volume = fields['water_volume_ml'] as String;
      fields['water_volume_ml'] = volume.isEmpty
          ? null
          : volume.replaceAll(',', '.');
      await widget.api.save(widget.log?['id'] as String?, fields);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = journalError(error);
      });
    }
  }

  Widget _field(String key) {
    final (label, limit) = _fields[key]!;
    final isWater = key == 'water_volume_ml';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        enabled: !_saving,
        controller: _controllers[key],
        maxLength: limit,
        maxLines: key == 'notes' ? 4 : 1,
        keyboardType: isWater
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          helperText: isWater ? 'Opsional. Contoh: 250,5 mL.' : null,
        ),
        validator: (value) {
          final text = value!.trim();
          if (key == 'plant_name' && text.isEmpty) {
            return 'Masukkan nama tanaman.';
          }
          if (isWater &&
              text.isNotEmpty &&
              !RegExp(r'^\d{1,6}([.,]\d{1,2})?$').hasMatch(text)) {
            return 'Masukkan 0–999999,99 mL dengan maksimal dua angka desimal.';
          }
          return null;
        },
      ),
    );
  }

  Widget _section(IconData icon, String title, List<Widget> children) =>
      Container(
        decoration: JournalStyle.panel(const Color(0xfffffefa)),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: JournalStyle.soft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: JournalStyle.leaf, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: JournalStyle.leaf,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(_occurred);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(_occurred),
    );
    final editing = widget.log != null;
    return Theme(
      data: JournalStyle.theme(context),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _cancel();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(editing ? 'Ubah catatan' : 'Tambah catatan'),
          ),
          body: DecoratedBox(
            decoration: JournalStyle.background,
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: editing
                                ? 'Perbarui catatan '
                                : 'Catat perkembangan ',
                            children: const [
                              TextSpan(
                                text: 'tanamanmu.',
                                style: TextStyle(color: JournalStyle.olive),
                              ),
                            ],
                          ),
                          style: JournalStyle.heading,
                        ),
                        const SizedBox(height: 20),
                        _section(
                          Icons.event_note_outlined,
                          'Rincian aktivitas',
                          [
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              initialValue: _plant ?? _unlinkedPlant,
                              decoration: const InputDecoration(
                                labelText: 'Tanaman koleksi',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: _unlinkedPlant,
                                  child: Text('Tanpa tautan koleksi'),
                                ),
                                for (final plant in widget.plants)
                                  DropdownMenuItem(
                                    value: plant['id'] as int,
                                    child: Text(
                                      plant['nama_panggilan'] as String,
                                    ),
                                  ),
                              ],
                              onChanged: _saving || widget.initialPlant != null
                                  ? null
                                  : (id) => setState(() {
                                      _plant = id == _unlinkedPlant ? null : id;
                                      if (_plant != null) {
                                        final plant = widget.plants.firstWhere(
                                          (plant) => plant['id'] == id,
                                        );
                                        _controllers['plant_name']!.text =
                                            plant['nama_panggilan'] as String;
                                        _controllers['plant_species']!.text =
                                            plant['nama_ilmiah'] as String? ??
                                            '';
                                      }
                                    }),
                            ),
                            const SizedBox(height: 12),
                            _field('plant_name'),
                            _field('plant_species'),
                            _field('plant_type'),
                            Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.event),
                                title: const Text('Waktu aktivitas'),
                                subtitle: Text('$date · $time'),
                                onTap: _saving ? null : _pickDate,
                              ),
                            ),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _activity,
                              decoration: const InputDecoration(
                                labelText: 'Aktivitas',
                              ),
                              items: journalOptions(
                                widget.choices,
                                'activities',
                              ),
                              onChanged: _saving
                                  ? null
                                  : (value) => _activity = value,
                              validator: (value) =>
                                  value == null ? 'Pilih aktivitas.' : null,
                            ),
                          ],
                        ),
                        _section(
                          Icons.spa_outlined,
                          'Kesehatan dan perawatan',
                          [
                            _field('water_volume_ml'),
                            _field('fertilizer_type'),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _health,
                              decoration: const InputDecoration(
                                labelText: 'Kondisi tanaman',
                              ),
                              items: journalOptions(
                                widget.choices,
                                'health_statuses',
                              ),
                              onChanged: _saving
                                  ? null
                                  : (value) => _health = value!,
                            ),
                            const SizedBox(height: 12),
                            _field('health_tags'),
                          ],
                        ),
                        _section(Icons.notes_outlined, 'Foto dan catatan', [
                          _field('notes'),
                          if ((widget.log?['photo'] as String?)?.isNotEmpty ??
                              false)
                            Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Hapus foto yang ada'),
                                value: _removePhoto,
                                onChanged: _saving
                                    ? null
                                    : (value) =>
                                          setState(() => _removePhoto = value!),
                              ),
                            ),
                        ]),
                        if (_error != null)
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: Text(
                            _saving
                                ? 'Menyimpan…'
                                : editing
                                ? 'Simpan perubahan'
                                : 'Simpan catatan',
                          ),
                        ),
                        TextButton(
                          onPressed: _saving ? null : _cancel,
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
