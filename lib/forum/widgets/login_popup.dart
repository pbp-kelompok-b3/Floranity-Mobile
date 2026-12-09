import 'package:floranity_mobile/forum/services/auth_state.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void showLoginPopup(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => const LoginForm(),
  );
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await context.read<AuthState>().login(
            _usernameController.text.trim(),
            _passwordController.text,
          );

      if (!mounted) return;
      Navigator.of(context).pop(); // tutup dialog saja
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _errorMessage = "Login gagal. Mohon coba lagi";
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Login Dibutuhkan",
                  style: TextStyle(
                    color: Color.fromARGB(255, 20, 59, 48),
                    fontSize: 20.0,
                    fontWeight: .w700
                  ),
                ),
                const SizedBox(height: 4),
                const Text("Silahkan login terlebih dahulu"),
                const SizedBox(height: 16),

                // Field username
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    hintText: "Username",
                    labelText: "Username",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? "Username tidak boleh kosong"
                          : null,
                ),
                const SizedBox(height: 12),

                // Field password
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: "Password",
                    labelText: "Password",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  validator: (value) => (value == null || value.isEmpty)
                      ? "Password tidak boleh kosong"
                      : null,
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Tombol submit
                FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  style: const ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(Color.fromARGB(255, 20, 59, 48),),
                    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 10.0, horizontal: 16.0),),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Login"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}