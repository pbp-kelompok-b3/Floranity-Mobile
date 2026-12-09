import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../journal_api.dart';
import '../models/journal_data.dart';
import '../theme/journal_style.dart';

List<DropdownMenuItem<String>> journalOptions(List<JournalChoice> choices) => [
  for (final choice in choices)
    DropdownMenuItem(value: choice.value, child: Text(choice.label)),
];

enum _JournalField {
  name('Nama tanaman', 150),
  species('Nama ilmiah', 200),
  type('Jenis tanaman', 100),
  water('Volume air (mL)', 9),
  fertilizer('Jenis pupuk', 120),
  tags('Pengamatan (pisahkan dengan koma)', 250),
  notes('Catatan', null);

  const _JournalField(this.label, this.limit);
  final String label;
  final int? limit;
}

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
  final JournalChoices choices;
  final List<Tanaman> plants;
  final JournalEntry? log;
  final Tanaman? initialPlant;

  @override
  State<JournalForm> createState() => _JournalFormState();
}

class _JournalFormState extends State<JournalForm> {
  static const _unlinkedPlant = 0;
  final _form = GlobalKey<FormState>();
  late final Map<_JournalField, TextEditingController> _controllers;
  late final List<JournalChoice> _activities;
  late final List<JournalChoice> _healthStatuses;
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
    final initialValues = {
      _JournalField.name: log?.plantName,
      _JournalField.species: log?.plantSpecies,
      _JournalField.type: log?.plantType,
      _JournalField.water: log?.waterVolume,
      _JournalField.fertilizer: log?.fertilizer,
      _JournalField.tags: log?.healthTags,
      _JournalField.notes: log?.notes,
    };
    _controllers = {
      for (final field in _JournalField.values)
        field: TextEditingController(text: initialValues[field]),
    };
    _activity = log?.activity;
    _health = log?.health ?? 'unknown';
    _activities = [
      ...widget.choices.activities,
      if (log != null &&
          !widget.choices.activities.any(
            (choice) => choice.value == log.activity,
          ))
        JournalChoice(log.activity, log.activityLabel),
    ];
    _healthStatuses = [
      ...widget.choices.healthStatuses,
      if (!widget.choices.healthStatuses.any(
        (choice) => choice.value == _health,
      ))
        JournalChoice(_health, log?.healthLabel ?? 'Tidak diketahui'),
    ];
    _plant = log?.plantId;
    if (widget.initialPlant case final plant?) _selectPlant(plant.id);
    _occurred = log?.occurredAt ?? DateTime.now();
    _originalDraft = _draft;
  }

  void _selectPlant(int? id) {
    _plant = id == _unlinkedPlant ? null : id;
    final original = widget.log;
    if (_plant != null && original != null && original.plantId == _plant) {
      _controllers[_JournalField.name]!.text = original.plantName;
      _controllers[_JournalField.species]!.text = original.plantSpecies;
      return;
    }
    final plant = widget.plants
        .where((plant) => plant.id == _plant)
        .firstOrNull;
    if (plant == null) return;
    _controllers[_JournalField.name]!.text = plant.namaPanggilan;
    _controllers[_JournalField.species]!.text = plant.namaIlmiah;
  }

  String _text(_JournalField field) => _controllers[field]!.text.trim();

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
      final log = widget.log;
      final linkChanged = log?.plantId != _plant;
      // The API copies the collection name and species for new linked entries.
      final sendPlantIdentity = _plant == null || (log != null && linkChanged);
      final volume = _text(_JournalField.water);
      await widget.api.save(log?.id, {
        if (log == null || linkChanged) 'plant': _plant,
        if (sendPlantIdentity) 'plant_name': _text(_JournalField.name),
        if (sendPlantIdentity) 'plant_species': _text(_JournalField.species),
        'plant_type': _text(_JournalField.type),
        'water_volume_ml': volume.isEmpty ? null : volume.replaceAll(',', '.'),
        'fertilizer_type': _text(_JournalField.fertilizer),
        'health_tags': _text(_JournalField.tags),
        'notes': _text(_JournalField.notes),
        'occurred_at': _occurred.toUtc().toIso8601String(),
        if (log?.activity != _activity) 'activity': _activity,
        if (log?.health != _health) 'health_status': _health,
        if (_removePhoto) 'remove_photo': true,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = journalError(error);
      });
    }
  }

  Widget _field(_JournalField field) {
    final isWater = field == _JournalField.water;
    final linkedIdentity =
        _plant != null &&
        (field == _JournalField.name || field == _JournalField.species);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        enabled: !_saving,
        controller: _controllers[field],
        readOnly: linkedIdentity,
        maxLength: linkedIdentity ? null : field.limit,
        maxLines: field == _JournalField.notes ? 4 : 1,
        keyboardType: isWater
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(
          labelText: field.label,
          counterText: '',
          helperText: isWater ? 'Opsional. Contoh: 250,5 mL.' : null,
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (field == _JournalField.name && !linkedIdentity && text.isEmpty) {
            return 'Masukkan nama tanaman.';
          }
          if (isWater &&
              text.isNotEmpty &&
              !RegExp(r'^\d{1,6}([.,]\d{1,2})?$').hasMatch(text)) {
            return 'Masukkan 0-999999,99 mL dengan maksimal dua angka desimal.';
          }
          return null;
        },
      ),
    );
  }

  Widget _section(IconData icon, String title, List<Widget> children) =>
      Container(
        decoration: JournalStyle.panel(),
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
            leading: BackButton(onPressed: _cancel),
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
                                    value: plant.id,
                                    child: Text(plant.namaPanggilan),
                                  ),
                                if (_plant case final id?
                                    when !widget.plants.any(
                                      (plant) => plant.id == id,
                                    ))
                                  DropdownMenuItem(
                                    value: id,
                                    child: const Text('Tanaman tertaut'),
                                  ),
                              ],
                              onChanged: _saving || widget.initialPlant != null
                                  ? null
                                  : (id) => setState(() => _selectPlant(id)),
                            ),
                            const SizedBox(height: 12),
                            _field(_JournalField.name),
                            _field(_JournalField.species),
                            _field(_JournalField.type),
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
                              items: journalOptions(_activities),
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
                            _field(_JournalField.water),
                            _field(_JournalField.fertilizer),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _health,
                              decoration: const InputDecoration(
                                labelText: 'Kondisi tanaman',
                              ),
                              items: journalOptions(_healthStatuses),
                              onChanged: _saving
                                  ? null
                                  : (value) => _health = value!,
                            ),
                            const SizedBox(height: 12),
                            _field(_JournalField.tags),
                          ],
                        ),
                        _section(Icons.notes_outlined, 'Foto dan catatan', [
                          _field(_JournalField.notes),
                          if (widget.log?.photo?.isNotEmpty ?? false)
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
                                ? 'Menyimpan.'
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
