import 'package:flutter/material.dart';

import 'home_panel.dart';

class GuestBanner extends StatelessWidget {
  const GuestBanner({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin, onRegister;

  @override
  Widget build(BuildContext context) => HomePanel(
    tinted: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HomeHeading('Rawat tanamanmu'),
                  SizedBox(height: 6),
                  Text('Kenali tanaman dan ikuti perkembangannya.'),
                ],
              ),
            ),
            const SizedBox(width: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/landing/monstera.jpg',
                width: 80,
                height: 90,
                fit: BoxFit.cover,
                alignment: const Alignment(0, 0.3),
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(onPressed: onLogin, child: const Text('Masuk')),
            OutlinedButton(onPressed: onRegister, child: const Text('Daftar')),
          ],
        ),
      ],
    ),
  );
}
