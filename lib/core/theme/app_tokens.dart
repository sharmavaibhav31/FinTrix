import 'package:flutter/material.dart';

/// Design tokens for FinTrix 2.0 (SRS Section 7).
/// Direction: a private bank statement, calm and typographic.
class AppColorTokens {
  final Color background;
  final Color surface;
  final Color text;
  final Color mutedText;
  final Color accent;
  final Color onAccent;
  final Color highlight;
  final Color negative;
  final Color hairline;

  const AppColorTokens({
    required this.background,
    required this.surface,
    required this.text,
    required this.mutedText,
    required this.accent,
    required this.onAccent,
    required this.highlight,
    required this.negative,
    required this.hairline,
  });

  static const AppColorTokens light = AppColorTokens(
    background: Color(0xFFF6F3EC),
    surface: Color(0xFFFFFDF8),
    text: Color(0xFF16191A),
    mutedText: Color(0xFF5C6360),
    accent: Color(0xFF12513F),
    onAccent: Color(0xFFFFFDF8),
    highlight: Color(0xFFA8874A),
    negative: Color(0xFF9B3030),
    hairline: Color(0x1F16191A),
  );

  static const AppColorTokens dark = AppColorTokens(
    background: Color(0xFF0E1112),
    surface: Color(0xFF171B1D),
    text: Color(0xFFF1EDE4),
    mutedText: Color(0xFFA3ABA7),
    accent: Color(0xFF6FC2A4),
    onAccent: Color(0xFF0E1112),
    highlight: Color(0xFFCBB07A),
    negative: Color(0xFFE58B84),
    hairline: Color(0x24F1EDE4),
  );
}

/// 4/8 spacing grid (SRS Section 7).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Corner radii (SRS Section 7): 12 controls, 20 cards, 28 sheets, pill chips.
class AppRadii {
  const AppRadii._();

  static const double control = 12;
  static const double card = 20;
  static const double sheet = 28;
  static const double pill = 999;
}

/// Motion durations (SRS Section 7): 150-300 ms, purposeful.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Curve standard = Curves.easeOutCubic;
}

