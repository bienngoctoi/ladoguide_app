import 'package:flutter/material.dart';
import '../design/app_design.dart';

class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: LadoColors.ink,
          brightness: brightness,
        ).copyWith(
          primary: dark ? LadoColors.accent : LadoColors.ink,
          onPrimary: dark ? LadoColors.ink : Colors.white,
          secondary: LadoColors.accent,
          onSecondary: LadoColors.ink,
          surface: dark ? const Color(0xFF191C1A) : LadoColors.canvas,
          surfaceContainerHighest: dark
              ? const Color(0xFF2B302D)
              : LadoColors.surface,
          onSurface: dark ? Colors.white : LadoColors.ink,
        );
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'Geist',
      visualDensity: VisualDensity.standard,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return theme.copyWith(
      textTheme: theme.textTheme
          .copyWith(
            displaySmall: const TextStyle(
              fontSize: 38,
              height: 1.12,
              fontWeight: FontWeight.w500,
              letterSpacing: -1.5,
            ),
            headlineLarge: const TextStyle(
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w500,
              letterSpacing: -1,
            ),
            headlineSmall: const TextStyle(
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w500,
              letterSpacing: -.6,
            ),
            titleLarge: const TextStyle(
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
            titleMedium: const TextStyle(
              fontSize: 16,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
            bodyLarge: const TextStyle(fontSize: 16, height: 1.6),
            bodyMedium: const TextStyle(fontSize: 15, height: 1.55),
          )
          .apply(
            fontFamily: 'Geist',
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Geist',
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? const Color(0xFF242926) : LadoColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: shape,
          textStyle: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: shape,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF242926) : LadoColors.surface,
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: LadoColors.accent,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Geist',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .5),
        space: 32,
      ),
      chipTheme: theme.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selectedColor: LadoColors.accent,
        labelStyle: TextStyle(fontFamily: 'Geist', color: scheme.onSurface),
      ),
    );
  }
}
