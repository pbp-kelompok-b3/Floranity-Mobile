import 'package:flutter/material.dart';

class JournalStyle {
  static const leaf = Color(0xff244d3b);
  static const olive = Color(0xff657549);
  static const muted = Color(0xff5f6e62);
  static const paper = Color(0xfff7f7ef);
  static const soft = Color(0xffeef3e6);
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

  static BoxDecoration panel([Color color = Colors.white]) => BoxDecoration(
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
      colorScheme: ColorScheme.fromSeed(seedColor: leaf).copyWith(
        primary: leaf,
        onPrimary: Colors.white,
        onSurface: const Color(0xff1e3026),
        surface: const Color(0xfffffefa),
        onSurfaceVariant: muted,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xfffffefa),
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
      appBarTheme: const AppBarThemeData(
        backgroundColor: paper,
        foregroundColor: leaf,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
