import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../theme/home_theme.dart';

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.greeting,
    this.weather,
    this.initials,
    this.onAccount,
  });

  final String greeting;
  final String? weather;
  final String? initials;
  final VoidCallback? onAccount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Floranity',
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: KoleksiColors.leaf, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(
            child: Text(
              greeting,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: KoleksiColors.ink,
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                height: 1.12,
              ),
            ),
          ),
          if (onAccount != null) ...[
            const SizedBox(width: 12),
            IconButton.filledTonal(
              tooltip: 'Buka akun',
              onPressed: onAccount,
              style: IconButton.styleFrom(
                backgroundColor: HomeTheme.sage,
                foregroundColor: KoleksiColors.leaf,
              ),
              icon: initials?.trim().isNotEmpty == true
                  ? Text(
                      initials!,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    )
                  : const Icon(Icons.person_outline),
            ),
          ],
        ],
      ),
      if (weather case final summary?) ...[
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: HomeTheme.iconSurface,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_outlined,
                    size: 17,
                    color: KoleksiColors.leaf,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      summary,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
