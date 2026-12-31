import 'package:flutter/animation.dart';

/// Single source of truth for Dipnot's Editorial v2 design tokens and motion.
class DipnotDesignConfig {
  const DipnotDesignConfig._();

  static const String brandName = 'Dipnot';
  static const String brandTagline = 'Editoryal kitap notları ve sakin ritim';

  // Corner radii
  static const double cardRadius = 22.0;
  static const double bentoRadius = 20.0;
  static const double inputRadius = 16.0;
  static const double sheetRadius = 28.0;
  static const double pillRadius = 999.0;

  // Hairline & spacing rhythm
  static const double hairline = 1.0;
  static const double pageHorizontalPadding = 18.0;
  static const double sectionGap = 20.0;
  static const double listBottomPadding = 112.0;
  static const double minTouchTarget = 48.0;

  // Motion rules
  static const Duration pressDuration = Duration(milliseconds: 140);
  static const Duration transitionDuration = Duration(milliseconds: 240);
  static const Duration cardSwipeDuration = Duration(milliseconds: 260);
  static const Curve motionCurve = Curves.easeOutCubic;
  static const double pressScale = 0.97;
}
