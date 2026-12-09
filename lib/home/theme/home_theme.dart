import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';

abstract final class HomeTheme {
  static const contentWidth = 720.0;
  static const pagePadding = EdgeInsets.fromLTRB(20, 20, 20, 28);
  static const sectionSpacing = 20.0;
  static const gridSpacing = 10.0;

  static const sage = Color(0xFFDFEBCF);
  static const canvas = Color(0xFFF5F7F2);
  static const outline = Color(0xFFE1E7DD);
  static const iconSurface = Color(0xFFEEF3E9);
  static const onFeatured = Color(0xFFE2EDDB);
  static const featuredDecoration = BoxDecoration(
    borderRadius: BorderRadius.all(Radius.circular(24)),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [KoleksiColors.leafDark, KoleksiColors.leaf],
    ),
  );

  static const tileShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(18)),
    side: BorderSide(color: outline),
  );

  static BoxDecoration panelDecoration({required bool tinted}) => BoxDecoration(
    color: tinted ? sage : KoleksiColors.surface,
    borderRadius: const BorderRadius.all(Radius.circular(22)),
    border: Border.all(color: outline),
  );

  static TextStyle? headingStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: KoleksiColors.ink, fontWeight: FontWeight.w700);
}
