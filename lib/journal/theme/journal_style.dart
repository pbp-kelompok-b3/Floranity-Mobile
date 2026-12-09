import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:flutter/material.dart';

class JournalStyle {
  static const leaf = KoleksiColors.leaf;
  static const olive = Color(0xff657549);
  static const muted = Color(0xff5f6e62);
  static const paper = KoleksiColors.paper;
  static const soft = KoleksiColors.leafLight;
  static const line = Color(0xffdce4d8);

  static const heading = TextStyle(
    color: leaf,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 1.08,
    letterSpacing: -1.2,
  );

  static const background = BoxDecoration(
    color: paper,
    gradient: RadialGradient(
      center: Alignment.topLeft,
      radius: 1,
      colors: [Color(0xffeef2db), paper],
    ),
  );

  static BoxDecoration panel([Color color = KoleksiColors.surface]) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      );

  static ThemeData theme(BuildContext context) {
    final base = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: line),
    );
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: leaf,
        onPrimary: Colors.white,
        onSurface: KoleksiColors.ink,
        surface: KoleksiColors.surface,
        onSurfaceVariant: muted,
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: KoleksiColors.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: leaf, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: (base.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        ),
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: KoleksiColors.surface,
        foregroundColor: leaf,
        elevation: 0,
      ),
    );
  }
}
