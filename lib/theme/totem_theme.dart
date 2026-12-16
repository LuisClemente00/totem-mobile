import 'package:flutter/material.dart';

/// Official TOTEM visual system: midnight surfaces, electric cyan and ember orange.
abstract final class TotemColors {
  static const background = Color(0xFF080B18);
  static const surface = Color(0xFF141B2D);
  static const surfaceRaised = Color(0xFF19243A);
  static const surfaceHighlight = Color(0xFF20344D);
  static const cyan = Color(0xFF00C8FF);
  static const orange = Color(0xFFFF8A2A);
  static const violet = Color(0xFF9B68FF);
  static const text = Color(0xFFF7F4EE);
  static const muted = Color(0xFF9BA8BD);
  static const danger = Color(0xFFFF526B);
}

abstract final class TotemTheme {
  static ThemeData get dark {
    final scheme = const ColorScheme.dark(
      primary: TotemColors.orange,
      onPrimary: TotemColors.background,
      secondary: TotemColors.cyan,
      onSecondary: TotemColors.background,
      surface: TotemColors.surface,
      onSurface: TotemColors.text,
      error: TotemColors.danger,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: TotemColors.background,
      canvasColor: TotemColors.background,
      dividerColor: Colors.white12,
      appBarTheme: const AppBarTheme(
        backgroundColor: TotemColors.background,
        foregroundColor: TotemColors.text,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: TotemColors.text, fontSize: 15,
          fontWeight: FontWeight.w900, letterSpacing: 2,
        ),
        iconTheme: IconThemeData(color: TotemColors.cyan),
      ),
      cardTheme: CardThemeData(
        color: TotemColors.surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0x332FCBFF)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TotemColors.surface,
        hintStyle: const TextStyle(color: TotemColors.muted),
        labelStyle: const TextStyle(color: TotemColors.cyan),
        counterStyle: const TextStyle(color: TotemColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0x5545CFFF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0x5545CFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: TotemColors.orange, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: TotemColors.orange,
          foregroundColor: TotemColors.background,
          disabledBackgroundColor: TotemColors.surfaceHighlight,
          disabledForegroundColor: TotemColors.muted,
          textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TotemColors.cyan,
          side: const BorderSide(color: TotemColors.cyan, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: TotemColors.cyan),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? TotemColors.background : TotemColors.text),
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? TotemColors.cyan : TotemColors.surface),
          side: WidgetStateProperty.all(const BorderSide(color: Color(0x5545CFFF))),
          shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: TotemColors.surfaceRaised,
        contentTextStyle: TextStyle(color: TotemColors.text),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: TotemColors.orange,
        linearTrackColor: TotemColors.surfaceHighlight,
      ),
      iconTheme: const IconThemeData(color: TotemColors.cyan),
    );
  }
}
