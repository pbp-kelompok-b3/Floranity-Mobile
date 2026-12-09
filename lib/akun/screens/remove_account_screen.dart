import 'package:flutter/material.dart';

import '../account_controller.dart';
import '../services/account_api.dart';
import '../widgets/account_layout.dart';
import '../widgets/account_style.dart';

class RemoveAccountScreen extends StatefulWidget {
  const RemoveAccountScreen({super.key, required this.account});

  final AccountController account;

  @override
  State<RemoveAccountScreen> createState() => _RemoveAccountScreenState();
}

class _RemoveAccountScreenState extends State<RemoveAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _confirmation = TextEditingController();
  AccountApiException? _error;

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    if (widget.account.busy) return;
    setState(() => _error = null);
    if (_form.currentState?.validate() != true) return;
    try {
      await widget.account.deleteAccount(_confirmation.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Akun dan profilmu telah dihapus permanen.'),
        ),
      );
    } on AccountApiException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.account,
    builder: (context, _) {
      final busy = widget.account.busy;
      final name = widget.account.profile?.displayName;
      return AccountLayout(
        title: 'Hapus akun',
        canPop: !busy,
        child: AccountPanel(
          child: name == null
              ? const Text('Silakan masuk kembali untuk mengelola akunmu.')
              : Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Hapus akun permanen', style: heading(26)),
                      const AccountNotice(
                        'Akun, profil, foto unggahan, dan data yang terhubung akan dihapus permanen. Username yang sama tidak dapat didaftarkan kembali.',
                      ),
                      Text('Untuk melanjutkan, ketik $name.'),
                      if (_error != null &&
                          _error!.fields['confirmation'] == null)
                        AccountNotice(_error!.message, error: true),
                      AccountField(
                        label: 'Ketik nama tampilanmu untuk mengonfirmasi',
                        controller: _confirmation,
                        enabled: !busy,
                        maxLength: 100,
                        error: _error?.fields['confirmation'],
                        validator: (value) => value?.trim() == name
                            ? null
                            : 'Nama tampilan tidak sesuai.',
                      ),
                      const SizedBox(height: 24),
                      AccountButton(
                        'Hapus akun permanen',
                        onPressed: _remove,
                        destructive: true,
                        arrow: false,
                        busy: busy,
                      ),
                      const SizedBox(height: 8),
                      AccountLink(
                        'Batal',
                        onTap: busy ? null : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
        ),
      );
    },
  );
}
