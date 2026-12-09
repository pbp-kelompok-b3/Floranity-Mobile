import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../widgets/discard_changes_dialog.dart';
import '../account_controller.dart';
import '../services/account_api.dart';
import '../widgets/account_layout.dart';
import '../widgets/account_style.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.account});

  final AccountController account;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _maxPhotoSize = 5 * 1024 * 1024;
  final _form = GlobalKey<FormState>();
  late final _initialName = widget.account.profile?.displayName ?? '';
  late final _initialBio = widget.account.profile?.bio ?? '';
  late final _name = TextEditingController(text: _initialName);
  late final _bio = TextEditingController(text: _initialBio);
  Uint8List? _photo;
  String? _filename;
  bool _removePhoto = false;
  bool _picking = false;
  bool _confirmingDiscard = false;
  Map<String, String> _errors = {};
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    if (widget.account.busy || _picking || _confirmingDiscard) return;
    if (_name.text == _initialName &&
        _bio.text == _initialBio &&
        _photo == null &&
        !_removePhoto) {
      Navigator.of(context).pop();
      return;
    }
    _confirmingDiscard = true;
    final discard = await confirmDiscardChanges(
      context,
      'Perubahan profilmu belum disimpan.',
    );
    if (!mounted) return;
    _confirmingDiscard = false;
    if (discard) Navigator.of(context).pop();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _errors = {};
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        dialogTitle: 'Pilih foto profil',
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size != null && size > _maxPhotoSize) {
        if (mounted) {
          setState(() => _errors = {'photo': 'Ukuran foto maksimal 5 MB.'});
        }
        return;
      }
      final photo = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (photo.length > _maxPhotoSize) {
          _errors = {'photo': 'Ukuran foto maksimal 5 MB.'};
          return;
        }
        _photo = photo;
        _filename = file.name;
        _removePhoto = false;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _errors = {'photo': 'Foto belum dapat dibaca. Pilih file lain.'},
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (widget.account.busy || _picking) return;
    setState(() {
      _errors = {};
      _error = null;
    });
    if (_form.currentState?.validate() != true) return;
    try {
      await widget.account.updateProfile(
        displayName: _name.text.trim(),
        bio: _bio.text,
        removePhoto: _removePhoto,
        photo: _photo,
        filename: _filename,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    } on AccountApiException catch (error) {
      if (mounted) {
        setState(() {
          _errors = error.fields;
          _error =
              _errors['detail'] ??
              _errors['non_field_errors'] ??
              _errors['__all__'] ??
              (_errors.isEmpty ? error.message : null);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.account,
    builder: (context, _) {
      final profile = widget.account.profile;
      final busy = widget.account.busy;
      return AccountLayout(
        title: 'Edit profil',
        canPop: false,
        onBack: busy || _picking ? null : _cancel,
        child: AccountPanel(
          child: profile == null
              ? const Text('Silakan masuk kembali untuk mengelola profilmu.')
              : Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ProfileAvatar(profile, size: 88),
                      ),
                      const SizedBox(height: 12),
                      Text('Informasi profil', style: heading(26)),
                      const Text(
                        'Nama, foto, dan bio tampil di profil publikmu.',
                        style: mutedStyle,
                      ),
                      if (_error != null) AccountNotice(_error!, error: true),
                      AccountField(
                        label: 'Nama tampilan',
                        controller: _name,
                        enabled: !busy,
                        maxLength: 100,
                        hint: 'Nama yang ingin kamu gunakan',
                        error: _errors['display_name'],
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Wajib diisi.'
                            : null,
                      ),
                      AccountField(
                        label: 'Bio',
                        controller: _bio,
                        enabled: !busy,
                        maxLines: 5,
                        maxLength: 500,
                        help: 'Maksimal 500 karakter.',
                        error: _errors['bio'],
                      ),
                      const SizedBox(height: 20),
                      Text('Foto profil', style: heading(18)),
                      const Text(
                        'JPG, PNG, atau WebP. Maksimal 5 MB.',
                        style: fineStyle,
                      ),
                      Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AccountLink(
                            'Pilih foto',
                            onTap: busy || _picking ? null : _pickPhoto,
                          ),
                          if (_filename != null)
                            Text(_filename!, style: fineStyle),
                          if (_photo != null)
                            IconButton(
                              tooltip: 'Batalkan foto baru',
                              onPressed: busy || _picking
                                  ? null
                                  : () => setState(() {
                                      _photo = null;
                                      _filename = null;
                                    }),
                              icon: const Icon(Icons.close),
                            ),
                        ],
                      ),
                      if (_errors['photo'] != null)
                        AccountNotice(_errors['photo']!, error: true),
                      if ((profile.avatarUrl ?? '').isNotEmpty)
                        Material(
                          type: MaterialType.transparency,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text('Hapus foto profil'),
                            value: _removePhoto,
                            onChanged: busy || _picking
                                ? null
                                : (value) => setState(() {
                                    _removePhoto = value ?? false;
                                    if (_removePhoto) {
                                      _photo = null;
                                      _filename = null;
                                    }
                                  }),
                          ),
                        ),
                      const SizedBox(height: 16),
                      AccountButton(
                        'Simpan perubahan',
                        onPressed: _picking ? null : _save,
                        busy: busy,
                      ),
                      AccountLink(
                        'Batal',
                        onTap: busy || _picking ? null : _cancel,
                      ),
                    ],
                  ),
                ),
        ),
      );
    },
  );
}
