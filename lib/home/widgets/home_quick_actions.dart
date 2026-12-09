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
  Widget build(BuildContext context) => _HomeTile(
    surface: KoleksiColors.surface,
    onTap: onTap,
    children: [
      Row(
        children: [
          Icon(icon, color: KoleksiColors.leaf, size: 17),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.actions});

  final List<
    ({IconData icon, String label, String? description, VoidCallback onTap})
  >
  actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 600 && actions.length >= 4
          ? 4
          : 2;
      final width =
          (constraints.maxWidth - HomeTheme.gridSpacing * (columns - 1)) /
          columns;
      return Wrap(
        spacing: HomeTheme.gridSpacing,
        runSpacing: HomeTheme.gridSpacing,
        children: [
          for (final action in actions)
            SizedBox(
              width: width,
              child: _HomeTile(
                onTap: action.onTap,
                surface: KoleksiColors.surface,
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: HomeTheme.iconSurface,
                    foregroundColor: KoleksiColors.leaf,
                    child: Icon(action.icon, size: 19),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    action.label,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (action.description case final description?)
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.children,
    required this.onTap,
    required this.surface,
  });

  final List<Widget> children;
  final VoidCallback onTap;
  final Color surface;

  @override
  Widget build(BuildContext context) => Material(
    color: surface,
    shape: HomeTheme.tileShape,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  );
}
