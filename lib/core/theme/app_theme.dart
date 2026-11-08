import 'package:flutter/material.dart';
import 'app_tokens.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(AppColorTokens.light, Brightness.light);

  static ThemeData dark() => _build(AppColorTokens.dark, Brightness.dark);

  static ThemeData _build(AppColorTokens tokens, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: tokens.onAccent,
      secondary: tokens.highlight,
      onSecondary: tokens.text,
      error: tokens.negative,
      onError: tokens.surface,
      surface: tokens.surface,
      onSurface: tokens.text,
      outline: tokens.hairline,
    );

    const amountStyle = TextStyle(
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.background,
      dividerColor: tokens.hairline,
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: tokens.hairline, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.onAccent,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.text,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: tokens.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: tokens.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: tokens.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
      ),
      textTheme: TextTheme(
        displaySmall: amountStyle.copyWith(
          fontFamily: 'Fraunces',
          fontSize: 32,
          fontWeight: FontWeight.w600,
          color: tokens.text,
          letterSpacing: -0.5,
        ),
        headlineSmall: amountStyle.copyWith(
          fontFamily: 'Fraunces',
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: tokens.text,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: tokens.text,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: tokens.text,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: tokens.mutedText,
        ),
        labelLarge: amountStyle.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tokens.text,
        ),
      ),
      extensions: [AppThemeExtension(tokens: tokens)],
    );
  }
}

class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final AppColorTokens tokens;

  const AppThemeExtension({required this.tokens});

  @override
  AppThemeExtension copyWith({AppColorTokens? tokens}) =>
      AppThemeExtension(tokens: tokens ?? this.tokens);

  @override
  AppThemeExtension lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppThemeX on BuildContext {
  AppColorTokens get tokens =>
      Theme.of(this).extension<AppThemeExtension>()?.tokens ??
      AppColorTokens.light;
}

