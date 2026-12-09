import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_auth_state.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

/// Kartu login ramah guest untuk tab "Koleksi Saya" maupun dialog autentikasi.
class KoleksiAuthCard extends StatefulWidget {
  const KoleksiAuthCard({
    super.key,
    required this.authState,
    required this.onLoginSuccess,
    this.onExploreCatalog,
    this.isDialog = false,
  });

  final KoleksiAuthState authState;
  final Future<void> Function() onLoginSuccess;
  final VoidCallback? onExploreCatalog;
  final bool isDialog;

  @override
  State<KoleksiAuthCard> createState() => _KoleksiAuthCardState();
}

class _KoleksiAuthCardState extends State<KoleksiAuthCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.authState.isBusy) return;
    if (_formKey.currentState?.validate() != true) return;

    final ok = await widget.authState.login(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (ok) {
      _passwordController.clear();
      await widget.onLoginSuccess();
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: KoleksiColors.paper,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KoleksiColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KoleksiColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KoleksiColors.leaf, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authState,
      builder: (context, _) {
        final isBusy = widget.authState.isBusy;
        final errorMessage = widget.authState.errorMessage;

        final card = Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: KoleksiColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: KoleksiColors.border),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: KoleksiColors.leafLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.yard_outlined,
                        color: KoleksiColors.leaf,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Masuk untuk kelola koleksimu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: KoleksiColors.leaf,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Masuk dengan akun Floranity untuk menyimpan, mengubah, dan merawat daftar tanaman pribadimu. Katalog Spesies tetap dapat dijelajahi tanpa login.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: KoleksiColors.muted,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _usernameController,
                  enabled: !isBusy,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => widget.authState.clearError(),
                  decoration: _inputDecoration(label: 'Nama pengguna'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Masukkan nama pengguna.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  enabled: !isBusy,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => widget.authState.clearError(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: _inputDecoration(
                    label: 'Kata sandi',
                    suffixIcon: IconButton(
                      onPressed: isBusy
                          ? null
                          : () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      tooltip: _obscurePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Masukkan kata sandi.';
                    }
                    return null;
                  },
                ),
                if (errorMessage != null && errorMessage.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: KoleksiColors.danger),
                    ),
                    child: Text(
                      errorMessage,
                      style: const TextStyle(
                        fontSize: 13,
                        color: KoleksiColors.danger,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: isBusy ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: KoleksiColors.leaf,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Masuk'),
                ),
                if (widget.onExploreCatalog != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: isBusy ? null : widget.onExploreCatalog,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KoleksiColors.leaf,
                      side: const BorderSide(color: KoleksiColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Jelajahi Katalog Spesies'),
                  ),
                ],
              ],
            ),
          ),
        );

        if (widget.isDialog) {
          return card;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: card,
            ),
          ),
        );
      },
    );
  }
}
