import 'package:flutter/material.dart';

import '../koleksi/theme/koleksi_theme.dart';
import '../koleksi/widgets/koleksi_ui_helpers.dart';

class ForumPage extends StatelessWidget {
  const ForumPage({super.key, this.onOpenCatalog});

  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KoleksiColors.paper,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: KoleksiStateCard(
                icon: Icons.forum_outlined,
                message: 'Diskusi dan observasi belum tersedia di aplikasi.',
                actionLabel: 'Jelajahi katalog',
                onAction: onOpenCatalog,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
