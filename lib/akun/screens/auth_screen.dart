import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../account_controller.dart';
import '../services/account_api.dart';
import '../widgets/account_layout.dart';
import '../widgets/account_style.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.account, this.register = false});

  final AccountController account;
  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Map<String, String> _fields = {};
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.account.busy) return;
    setState(() {
      _fields = {};
      _error = null;
    });
    if (_form.currentState?.validate() != true) return;

    try {
      if (widget.register) {
        await widget.account.register(
          _username.text,
          _password.text,
          _confirmation.text,
        );
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(_username.text.trim());
        messenger.showSnackBar(
          const SnackBar(content: Text('Akun berhasil dibuat. Silakan masuk.')),
        );
      } else {
        await widget.account.login(_username.text, _password.text);
        if (mounted) _password.clear();
      }
    } on AccountApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _fields = error.fields;
        _error =
            _fields['non_field_errors'] ??
            _fields['__all__'] ??
            _fields['detail'] ??
            (_fields.isEmpty ? error.message : null);
      });
    }
  }

  Future<void> _openRegistration() async {
    final username = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(account: widget.account, register: true),
      ),
    );
    if (mounted && username != null) {
      _username.text = username;
      _password.clear();
      setState(() {
        _fields = {};
        _error = null;
      });
    }
  }

  String? _required(String? value) =>
      value == null || value.isEmpty ? 'Wajib diisi.' : null;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.account,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final register = widget.register;
    final busy = widget.account.busy;
    final error = _error ?? (!register ? widget.account.sessionNotice : null);
    return AccountLayout(
      title: register ? 'Daftar' : null,
      canPop: !busy,
      child: AccountPanel(
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!register)
                  Container(
                    constraints: const BoxConstraints(minHeight: 110),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: soft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ruang kecil untuk tumbuh lebih baik.',
                            style: heading(23).copyWith(color: primary),
                          ),
                        ),
                        SvgPicture.asset('assets/images/plant.svg', width: 88),
                      ],
                    ),
                  ),
                if (!register) const SizedBox(height: 24),
                Text(
                  register
                      ? 'Mulai kebun ceritamu.'
                      : 'Kembali ke ruang tumbuhmu.',
                  style: heading(25),
                ),
                const SizedBox(height: 8),
                Text(
                  register
                      ? 'Buat akun untuk merawat tanaman dan berbagi cerita.'
                      : 'Masuk dengan username dan password akun Floranity.',
                  style: mutedStyle,
                ),
                if (error != null) AccountNotice(error, error: true),
                AccountField(
                  label: 'Username',
                  controller: _username,
                  enabled: !busy,
                  maxLength: 150,
                  validator: (value) => _required(value?.trim()),
                  autofillHints: const [AutofillHints.username],
                  error: _fields['username'],
                ),
                AccountField(
                  label: 'Password',
                  controller: _password,
                  enabled: !busy,
                  obscure: true,
                  validator: _required,
                  autofillHints: [
                    register
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  error: _fields[register ? 'password1' : 'password'],
                  help: register
                      ? 'Minimal 8 karakter dan tidak seluruhnya angka.'
                      : null,
                ),
                if (register)
                  AccountField(
                    label: 'Konfirmasi password',
                    controller: _confirmation,
                    enabled: !busy,
                    obscure: true,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (value) =>
                        _required(value) ??
                        (value != _password.text
                            ? 'Password belum sama.'
                            : null),
                    error: _fields['password2'],
                  ),
                const SizedBox(height: 24),
                AccountButton(
                  register ? 'Daftar' : 'Masuk',
                  onPressed: _submit,
                  busy: busy,
                ),
                const SizedBox(height: 12),
                AccountLink(
                  register
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Daftar',
                  onTap: busy
                      ? null
                      : register
                      ? () => Navigator.of(context).pop()
                      : _openRegistration,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
