import 'package:flutter/material.dart';

/// Semantic color tokens for Dipnot's warm editorial light and dark palettes.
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
    background: Color(0xFFFAF7F2),
    cardSurface: Color(0xFFFFFFFF),
    secondarySurface: Color(0xFFF2ECE1),
    textPrimary: Color(0xFF1F1D1A),
    textSecondary: Color(0xFF6B655D),
    accent: Color(0xFF9E4728),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF2E6B49),
    borderSubtle: Color(0xFFE5DDD0),
  );

  static const dark = DipnotColors(
    background: Color(0xFF161513),
    cardSurface: Color(0xFF211F1C),
    secondarySurface: Color(0xFF2C2925),
    textPrimary: Color(0xFFF2EDE4),
    textSecondary: Color(0xFFA69F95),
    accent: Color(0xFFD98A54),
    onAccent: Color(0xFF161513),
    success: Color(0xFF5FA87D),
    borderSubtle: Color(0xFF35312C),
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
