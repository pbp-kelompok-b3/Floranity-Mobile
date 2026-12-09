import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'account_controller.dart';
import 'screens/auth_screen.dart';
import 'screens/profile_screen.dart';

class AkunPage extends StatelessWidget {
  const AkunPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountController>();
    final profile = account.profile;
    return profile == null
        ? AuthScreen(account: account)
        : ProfileScreen(account: account, profile: profile);
  }
}
