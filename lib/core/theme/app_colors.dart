import 'package:flutter/material.dart';

/// Semantic color tokens for Dipnot's warm editorial light and dark palettes.
/// Both palettes enforce WCAG AA+ contrast for primary and secondary ink.
@immutable
class DipnotColors extends ThemeExtension<DipnotColors> {
  const DipnotColors({
    required this.background,
    required this.cardSurface,
    required this.secondarySurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.borderSubtle,
  });

  final Color background;
  final Color cardSurface;
  final Color secondarySurface;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color borderSubtle;

  static const light = DipnotColors(
    background: Color(0xFFF8F4EC),
    cardSurface: Color(0xFFFFFCF7),
    secondarySurface: Color(0xFFEFE8DC),
    textPrimary: Color(0xFF1B1916),
    textSecondary: Color(0xFF5E574E),
    accent: Color(0xFF9E4728),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF2D6A4A),
    borderSubtle: Color(0xFFE3DACB),
  );

  static const dark = DipnotColors(
    background: Color(0xFF12110F),
    cardSurface: Color(0xFF1C1A17),
    secondarySurface: Color(0xFF26231F),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFAEA69B),
    accent: Color(0xFFE08E57),
    onAccent: Color(0xFF141210),
    success: Color(0xFF63B082),
    borderSubtle: Color(0xFF332F29),
  );

  @override
  DipnotColors copyWith({
    Color? background,
    Color? cardSurface,
    Color? secondarySurface,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? borderSubtle,
  }) {
    return DipnotColors(
      background: background ?? this.background,
      cardSurface: cardSurface ?? this.cardSurface,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      borderSubtle: borderSubtle ?? this.borderSubtle,
    );
  }

  @override
  DipnotColors lerp(covariant ThemeExtension<DipnotColors>? other, double t) {
    if (other is! DipnotColors) return this;
    return DipnotColors(
      background: Color.lerp(background, other.background, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      secondarySurface:
          Color.lerp(secondarySurface, other.secondarySurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
    );
  }
}

/// Convenience accessor for [DipnotColors] from a [BuildContext].
extension DipnotColorsContext on BuildContext {
  DipnotColors get dipnotColors =>
      Theme.of(this).extension<DipnotColors>() ?? DipnotColors.light;
}
