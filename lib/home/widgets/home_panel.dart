import 'package:flutter/material.dart';

import '../theme/home_theme.dart';

class HomePanel extends StatelessWidget {
  const HomePanel({super.key, required this.child, this.tinted = false});

  final Widget child;
  final bool tinted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: HomeTheme.panelDecoration(tinted: tinted),
    child: child,
  );
}

class HomeHeading extends StatelessWidget {
  const HomeHeading(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(label, style: HomeTheme.headingStyle(context)),
  );
}
