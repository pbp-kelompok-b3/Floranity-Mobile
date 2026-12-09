import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';

abstract final class HomeTheme {
  static const contentWidth = 720.0;
  static const pagePadding = EdgeInsets.fromLTRB(20, 20, 20, 28);
  static const sectionSpacing = 18.0;
  static const gridSpacing = 10.0;

  static const sage = Color(0xFFDFEBCF);
  static const actionSurfaces = [
    Color(0xFFE6EDDE),
    Color(0xFFF1E7D5),
    Color(0xFFE6EEE8),
    Color(0xFFECE8F2),
  ];

  static const tileShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );

  static BoxDecoration panelDecoration({required bool tinted}) => BoxDecoration(
    color: tinted ? sage : KoleksiColors.surface,
    borderRadius: const BorderRadius.all(Radius.circular(22)),
  );

  static TextStyle? headingStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: KoleksiColors.ink, fontWeight: FontWeight.w700);
}
