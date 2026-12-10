import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'account_controller.dart';
import 'screens/auth_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/account_layout.dart';
import 'widgets/account_style.dart';

class AkunPage extends StatelessWidget {
  const AkunPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountController>();
    if (account.restoring) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Memulihkan sesi'),
      );
    }
    if (account.restoreError case final String error) {
      return AccountLayout(
        child: AccountPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sesi belum dapat dipulihkan', style: heading(24)),
              AccountNotice(error, error: true),
              AccountButton('Coba lagi', onPressed: account.restoreSession),
            ],
          ),
        ),
      );
    }
    final profile = account.profile;
    return profile == null
        ? AuthScreen(account: account)
        : ProfileScreen(account: account, profile: profile);
  }
}
