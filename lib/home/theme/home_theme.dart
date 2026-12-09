import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';

abstract final class HomeTheme {
  static const contentWidth = 720.0;
  static const pagePadding = EdgeInsets.fromLTRB(16, 16, 16, 32);
  static const sectionSpacing = 14.0;
  static const gridSpacing = 10.0;

  static const greetingDecoration = BoxDecoration(
    color: KoleksiColors.leaf,
    borderRadius: BorderRadius.all(Radius.circular(22)),
  );

  static const tileShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
    side: BorderSide(color: KoleksiColors.border),
  );

  static BoxDecoration panelDecoration({required bool tinted}) => BoxDecoration(
    color: tinted ? KoleksiColors.leafLight : KoleksiColors.surface,
    borderRadius: const BorderRadius.all(Radius.circular(18)),
    border: Border.all(color: KoleksiColors.border),
  );

  static TextStyle? headingStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: KoleksiColors.leaf, fontWeight: FontWeight.bold);
}
