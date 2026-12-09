import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/widgets/discard_changes_dialog.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

/// Form multi-langkah untuk menambah, menyalin dari katalog, atau mengubah tanaman.
class TanamanFormScreen extends StatefulWidget {
  const TanamanFormScreen({
    super.key,
    this.existingTanaman,
    this.initialSpesies,
    this.onSave,
  });

  final Tanaman? existingTanaman;
  final Spesies? initialSpesies;
  final Future<Tanaman> Function(Tanaman draft)? onSave;

  @override
  State<TanamanFormScreen> createState() => _TanamanFormScreenState();
}

class _TanamanFormScreenState extends State<TanamanFormScreen> {
  final _scrollController = ScrollController();
  final List<GlobalKey<FormState>> _stepKeys = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
  ];

  late final TextEditingController _namaController;
  late final TextEditingController _ilmiahController;
  late final TextEditingController _lokasiController;
  late final TextEditingController _tanggalController;
  late final TextEditingController _fotoController;
  late final TextEditingController _catatanController;

  late String _cahaya;
  late String _penyiraman;
  late String _kesulitan;
  int _currentStep = 0;
  late final Map<String, dynamic> _originalDraft;
  String? _saveError;
  bool _saving = false;
  bool _confirmingDiscard = false;
  bool _closingAfterSave = false;

  static const List<String> _stepTitles = [
    'Identitas',
    'Perawatan',
    'Foto dan pratinjau',
  ];

  static const List<String> _cahayaOptions = [
    '',
    'Matahari Penuh',
    'Matahari Sebagian',
    'Teduh Sebagian',
    'Teduh Penuh',
    'Cahaya tidak langsung',
    'Terang sampai teduh',
  ];

  static const List<String> _airOptions = [
    '',
    'Sering',
    'Rata-rata',
    'Sedang',
    'Sedikit',
    'Jarang',
    'Tidak perlu',
  ];

  static const List<String> _kesulitanOptions = [
    '',
    'Sangat mudah',
    'Mudah',
    'Sedang',
    'Sulit',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTanaman;
    final species = widget.initialSpesies;

    _namaController = TextEditingController(
      text: existing?.namaPanggilan ?? species?.namaUmum ?? '',
    );
    _ilmiahController = TextEditingController(
      text: existing?.namaIlmiah ?? species?.namaIlmiah ?? '',
    );
    _lokasiController = TextEditingController(text: existing?.lokasi ?? '');
    _tanggalController = TextEditingController(
      text: existing?.tanggalMulai ?? '',
    );
    _fotoController = TextEditingController(
      text: existing?.foto ?? species?.gambar ?? '',
    );
    _catatanController = TextEditingController(text: existing?.catatan ?? '');

    _cahaya = existing?.cahaya ?? species?.cahaya ?? '';
    _penyiraman = existing?.penyiraman ?? species?.penyiraman ?? '';
    _kesulitan = existing?.tingkatKesulitan ?? species?.tingkatKesulitan ?? '';
    _originalDraft = _buildDraft().toPayloadJson();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _namaController.dispose();
    _ilmiahController.dispose();
    _lokasiController.dispose();
    _tanggalController.dispose();
    _fotoController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  List<String> _mergeOption(List<String> base, String current) {
    if (current.isEmpty || base.contains(current)) return base;
    return [...base, current];
  }

  Tanaman _buildDraft() {
    final existing = widget.existingTanaman;
    final species = widget.initialSpesies;
    return Tanaman(
      id: existing?.id ?? 0,
      spesiesId: existing?.spesiesId ?? species?.id,
      namaPanggilan: _namaController.text.trim(),
      namaIlmiah: _ilmiahController.text.trim(),
      lokasi: _lokasiController.text.trim(),
      tanggalMulai: _tanggalController.text.trim().isEmpty
          ? null
          : _tanggalController.text.trim(),
      cahaya: _cahaya,
      penyiraman: _penyiraman,
      tingkatKesulitan: _kesulitan,
      foto: _fotoController.text.trim(),
      catatan: _catatanController.text.trim(),
      jumlahJurnal: existing?.jumlahJurnal ?? 0,
    );
  }

  String? _validateFotoUrl(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text.startsWith('/media/')) return null;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'Gunakan tautan http:// atau https:// yang valid.';
    }
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(2000);
    final lastDate = DateTime(now.year + 2);
    final parsed = DateTime.tryParse(_tanggalController.text.trim());
    var initialDate = parsed ?? now;
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() => _tanggalController.text = '$y-$m-$d');
    }
  }

  void _nextStep() {
    if (_stepKeys[_currentStep].currentState?.validate() != true) return;
    if (_currentStep < _stepTitles.length - 1) _goToStep(_currentStep + 1);
  }

  void _goToStep(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _currentStep = step);
    _scrollController.jumpTo(0);
  }

  Future<void> _cancel() async {
    if (_saving || _confirmingDiscard || _closingAfterSave) return;
    if (mapEquals(_originalDraft, _buildDraft().toPayloadJson())) {
      Navigator.of(context).pop();
      return;
    }
    _confirmingDiscard = true;
    final discard = await confirmDiscardChanges(
      context,
      'Perubahan tanaman ini belum disimpan.',
    );
    if (!mounted) return;
    _confirmingDiscard = false;
    if (discard) Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    if (_saving || _closingAfterSave) return;
    if (_stepKeys[_currentStep].currentState?.validate() != true) return;
    final draft = _buildDraft();
    final save = widget.onSave;
    if (save == null) {
      Navigator.of(context).pop(draft);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final saved = await save(draft);
      if (!mounted) return;
      _closingAfterSave = true;
      Navigator.of(context).pop(saved);
    } on KoleksiApiException catch (error) {
      if (mounted) setState(() => _saveError = error.message);
    } finally {
      if (mounted && !_closingAfterSave) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    Widget? suffixIcon,
  }) {
    return koleksiInputDecoration(
      label: label,
      hint: hint,
      suffixIcon: suffixIcon,
    );
  }

  Widget _buildStepBody() {
    switch (_currentStep) {
      case 0:
        return Form(
          key: _stepKeys[0],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaController,
                onChanged: (_) => setState(() {}),
                decoration: _inputDecoration(
                  label: 'Nama panggilan tanaman *',
                  hint: 'Misalnya: Monstera meja belajar',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama panggilan tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _ilmiahController,
                onChanged: (_) => setState(() {}),
                decoration: _inputDecoration(
                  label: 'Spesies / nama ilmiah',
                  hint: 'Pilih dari katalog atau tulis sendiri',
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Jika tanaman berasal dari katalog, kebutuhan cahaya dan air otomatis terisi pada langkah berikutnya.',
                style: TextStyle(fontSize: 12.5, color: KoleksiColors.muted),
              ),
            ],
          ),
        );
      case 1:
        final cahayaList = _mergeOption(_cahayaOptions, _cahaya);
        final airList = _mergeOption(_airOptions, _penyiraman);
        final kesulitanList = _mergeOption(_kesulitanOptions, _kesulitan);

        return Form(
          key: _stepKeys[1],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _lokasiController,
                onChanged: (_) => setState(() {}),
                decoration: _inputDecoration(
                  label: 'Lokasi',
                  hint: 'Misalnya: Balkon, teras depan, meja kerja',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _tanggalController,
                readOnly: true,
                onTap: _pickDate,
                decoration: _inputDecoration(
                  label: 'Dirawat sejak',
                  hint: 'YYYY-MM-DD',
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_tanggalController.text.isNotEmpty)
                        IconButton(
                          onPressed: () =>
                              setState(() => _tanggalController.clear()),
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Kosongkan tanggal',
                        ),
                      IconButton(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        tooltip: 'Pilih tanggal',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _cahaya,
                isExpanded: true,
                decoration: _inputDecoration(label: 'Kebutuhan cahaya'),
                items: [
                  for (final opt in cahayaList)
                    DropdownMenuItem(
                      value: opt,
                      child: Text(opt.isEmpty ? 'Belum ditentukan' : opt),
                    ),
                ],
                onChanged: (val) => setState(() => _cahaya = val ?? ''),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _penyiraman,
                isExpanded: true,
                decoration: _inputDecoration(label: 'Kebutuhan air'),
                items: [
                  for (final opt in airList)
                    DropdownMenuItem(
                      value: opt,
                      child: Text(opt.isEmpty ? 'Belum ditentukan' : opt),
                    ),
                ],
                onChanged: (val) => setState(() => _penyiraman = val ?? ''),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _kesulitan,
                isExpanded: true,
                decoration: _inputDecoration(label: 'Tingkat kesulitan'),
                items: [
                  for (final opt in kesulitanList)
                    DropdownMenuItem(
                      value: opt,
                      child: Text(opt.isEmpty ? 'Belum ditentukan' : opt),
                    ),
                ],
                onChanged: (val) => setState(() => _kesulitan = val ?? ''),
              ),
            ],
          ),
        );
      default:
        return Form(
          key: _stepKeys[2],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _fotoController,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.url,
                decoration: _inputDecoration(
                  label: 'Tautan URL foto tanaman',
                  hint: 'https://example.com/foto-tanaman.jpg',
                ),
                validator: _validateFotoUrl,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _catatanController,
                maxLines: 4,
                onChanged: (_) => setState(() {}),
                decoration: _inputDecoration(
                  label: 'Catatan',
                  hint: 'Catatan singkat tentang tanaman ini (jadwal pemupukan, media tanam, dll).',
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildPreviewPanel() {
    final draft = _buildDraft();
    final previewItem = Tanaman(
      id: draft.id,
      spesiesId: draft.spesiesId,
      namaPanggilan: draft.namaPanggilan.isEmpty
          ? 'Nama Tanaman'
          : draft.namaPanggilan,
      namaIlmiah: draft.namaIlmiah.isEmpty ? 'Nama Spesies' : draft.namaIlmiah,
      lokasi: draft.lokasi.isEmpty ? 'Lokasi belum diisi' : draft.lokasi,
      tanggalMulai: draft.tanggalMulai,
      cahaya: draft.cahaya,
      penyiraman: draft.penyiraman,
      tingkatKesulitan: draft.tingkatKesulitan,
      foto: draft.foto,
      catatan: draft.catatan,
      jumlahJurnal: draft.jumlahJurnal,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KoleksiColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.visibility_outlined,
                size: 18,
                color: KoleksiColors.leaf,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Pratinjau Kartu',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KoleksiColors.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tampilan kartu tanaman di koleksimu',
            style: TextStyle(fontSize: 12.5, color: KoleksiColors.muted),
          ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              width: 240,
              height: 270 + MediaQuery.textScalerOf(context).scale(48) - 48,
              child: IgnorePointer(
                child: TanamanCard(tanaman: previewItem, onTap: () {}),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingTanaman != null;

    return PopScope<Tanaman>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        backgroundColor: KoleksiColors.paper,
        appBar: AppBar(
          title: Text(isEdit ? 'Ubah info tanaman' : 'Tambah tanaman'),
          leading: BackButton(onPressed: _saving ? null : _cancel),
          automaticallyImplyLeading: false,
          backgroundColor: KoleksiColors.surface,
          foregroundColor: KoleksiColors.leaf,
          elevation: 0,
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;

            final formSection = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KoleksiColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Langkah ${_currentStep + 1} dari ${_stepTitles.length}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: Text(
                          _stepTitles[_currentStep],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (_currentStep + 1) / _stepTitles.length,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: KeyedSubtree(
                          key: ValueKey(_currentStep),
                          child: IgnorePointer(
                            ignoring: _saving,
                            child: ExcludeFocus(
                              excluding: _saving,
                              child: _buildStepBody(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_saveError case final error?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        ),
                      if (_saving)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Menyimpan tanaman',
                        ),
                      OverflowBar(
                        spacing: 8,
                        overflowSpacing: 8,
                        alignment: MainAxisAlignment.end,
                        children: [
                          if (_currentStep > 0) ...[
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _goToStep(_currentStep - 1),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: KoleksiColors.leaf,
                                side: const BorderSide(
                                  color: KoleksiColors.border,
                                ),
                              ),
                              child: const Text('Sebelumnya'),
                            ),
                          ],
                          FilledButton(
                            onPressed: _saving
                                ? null
                                : _currentStep < _stepTitles.length - 1
                                ? _nextStep
                                : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: KoleksiColors.leaf,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(104, 48),
                            ),
                            child: Text(
                              _saving
                                  ? 'Menyimpan…'
                                  : _currentStep < _stepTitles.length - 1
                                  ? 'Lanjut'
                                  : 'Simpan',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isWide && _currentStep == 2) ...[
                  const SizedBox(height: 16),
                  _buildPreviewPanel(),
                ],
              ],
            );

            return SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: formSection),
                            const SizedBox(width: 20),
                            Expanded(flex: 2, child: _buildPreviewPanel()),
                          ],
                        )
                      : formSection,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
