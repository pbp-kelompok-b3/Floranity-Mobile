import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../theme/home_theme.dart';

class HomeStatCard extends StatelessWidget {
  const HomeStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label, value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      _HomeTile(icon: icon, title: value, subtitle: label, onTap: onTap);
}

class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.actions});

  final List<
    ({IconData icon, String label, String? description, VoidCallback onTap})
  >
  actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: HomeTheme.gridSpacing,
      runSpacing: HomeTheme.gridSpacing,
      children: [
        for (final action in actions)
          SizedBox(
            width: (constraints.maxWidth - HomeTheme.gridSpacing) / 2,
            child: _HomeTile(
              icon: action.icon,
              title: action.label,
              subtitle: action.description,
              onTap: action.onTap,
            ),
          ),
      ],
    ),
  );
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: KoleksiColors.surface,
    shape: HomeTheme.tileShape,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: KoleksiColors.leaf),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (subtitle case final text?) Text(text),
          ],
        ),
      ),
    ),
  );
}
