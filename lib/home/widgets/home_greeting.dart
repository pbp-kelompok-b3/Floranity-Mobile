import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../theme/home_theme.dart';

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.greeting, this.weather});

  final String greeting;
  final String? weather;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: HomeTheme.greetingDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.yard_outlined, color: KoleksiColors.leafLight),
        const SizedBox(height: 12),
        Text(
          greeting,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        if (weather case final summary?) ...[
          const SizedBox(height: 12),
          Chip(
            avatar: const Icon(Icons.cloud_outlined, size: 18),
            label: Text(summary),
            backgroundColor: KoleksiColors.leafLight,
          ),
        ],
      ],
    ),
  );
}
