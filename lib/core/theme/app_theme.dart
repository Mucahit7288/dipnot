import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../design/design_config.dart';
import 'app_colors.dart';

/// Builds Dipnot's Editorial v2 warm light and dark Material 3 themes.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light, DipnotColors.light);

  static ThemeData dark() => _build(Brightness.dark, DipnotColors.dark);

  /// Editorial serif display style for screen headings and italic emphasis.
  static TextStyle editorialDisplayStyle(
    BuildContext context, {
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w600,
    bool italic = false,
    double height = 1.18,
    Color? color,
  }) {
    final palette = context.dipnotColors;
    return GoogleFonts.newsreader(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      height: height,
      letterSpacing: -0.3,
      color: color ?? palette.textPrimary,
    ).copyWith(
      fontFamilyFallback: const ['Georgia', 'serif'],
    );
  }

  /// Editorial serif text style for quotes and book titles.
  static TextStyle quoteStyle(
    BuildContext context, {
    double fontSize = 19,
    FontWeight fontWeight = FontWeight.w500,
    double height = 1.52,
    bool italic = false,
    Color? color,
  }) {
    final palette = context.dipnotColors;
    return GoogleFonts.newsreader(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      height: height,
      color: color ?? palette.textPrimary,
    ).copyWith(
      fontFamilyFallback: const ['Georgia', 'serif'],
    );
  }

  static ThemeData _build(Brightness brightness, DipnotColors palette) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
    );

    final colorScheme = baseScheme.copyWith(
      primary: palette.accent,
      onPrimary: palette.onAccent,
      secondary: palette.accent,
      onSecondary: palette.onAccent,
      surface: palette.cardSurface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerHighest: palette.secondarySurface,
      outline: palette.borderSubtle,
      outlineVariant: palette.borderSubtle,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      extensions: [palette],
    );

    final plusJakarta = GoogleFonts.plusJakartaSans();
    final textTheme = baseTheme.textTheme.apply(
      fontFamily: plusJakarta.fontFamily,
      fontFamilyFallback: const ['Roboto', 'sans-serif'],
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    return baseTheme.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.newsreader(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ).copyWith(
          fontFamilyFallback: const ['Georgia', 'serif'],
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DipnotDesignConfig.cardRadius),
          side: BorderSide(
            color: palette.borderSubtle,
            width: DipnotDesignConfig.hairline,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.cardSurface,
        indicatorColor: palette.secondarySurface,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.accent : palette.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.accent : palette.textSecondary,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        elevation: 2,
        shape: const CircleBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          minimumSize: const Size(
            DipnotDesignConfig.minTouchTarget,
            DipnotDesignConfig.minTouchTarget,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DipnotDesignConfig.pillRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: const Size(
            DipnotDesignConfig.minTouchTarget,
            DipnotDesignConfig.minTouchTarget,
          ),
          side: BorderSide(
            color: palette.textSecondary.withValues(alpha: 0.45),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DipnotDesignConfig.pillRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.accent,
          minimumSize: const Size(
            DipnotDesignConfig.minTouchTarget,
            DipnotDesignConfig.minTouchTarget,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DipnotDesignConfig.pillRadius),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.secondarySurface,
        selectedColor: palette.accent,
        checkmarkColor: palette.onAccent,
        labelStyle: textTheme.labelMedium?.copyWith(color: palette.textPrimary),
        secondaryLabelStyle:
            textTheme.labelMedium?.copyWith(color: palette.onAccent),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DipnotDesignConfig.pillRadius),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(DipnotDesignConfig.pillRadius),
            ),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: palette.borderSubtle),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent;
            }
            return palette.cardSurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.onAccent;
            }
            return palette.textPrimary;
          }),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.secondarySurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DipnotDesignConfig.inputRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DipnotDesignConfig.inputRadius),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DipnotDesignConfig.inputRadius),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
        hintStyle: TextStyle(color: palette.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.borderSubtle,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(DipnotDesignConfig.sheetRadius),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brightness == Brightness.light
            ? const Color(0xFF231F1B)
            : const Color(0xFFEDE6DA),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: brightness == Brightness.light
              ? const Color(0xFFF7F2EA)
              : const Color(0xFF1A1714),
        ),
        actionTextColor: brightness == Brightness.light
            ? const Color(0xFFF0A26B)
            : const Color(0xFF9E4728),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.borderSubtle,
        thickness: DipnotDesignConfig.hairline,
      ),
    );
  }
}
