import 'package:flutter/material.dart';
import 'tokens/color_tokens.dart';
import 'tokens/typography_tokens.dart';

abstract final class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ColorTokens.accentPrimary,
        brightness: Brightness.light,
        surface: ColorTokens.surfaceLight,
      ),
      scaffoldBackgroundColor: ColorTokens.surfaceLight,
      fontFamily: TypographyTokens.fontFamily,
      dividerColor: ColorTokens.borderLight,
      extensions: const [DevLensColorExtension.light()],
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ColorTokens.accentPrimary,
        brightness: Brightness.dark,
        surface: ColorTokens.surfaceDark,
      ),
      scaffoldBackgroundColor: ColorTokens.surfaceDark,
      fontFamily: TypographyTokens.fontFamily,
      dividerColor: ColorTokens.borderDark,
      extensions: const [DevLensColorExtension.dark()],
    );
  }
}

@immutable
class DevLensColorExtension extends ThemeExtension<DevLensColorExtension> {
  const DevLensColorExtension({
    required this.sidebar,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.sidebarItemActive,
    required this.surface100,
  });

  const DevLensColorExtension.light()
      : sidebar = ColorTokens.sidebarLight,
        border = ColorTokens.borderLight,
        textPrimary = ColorTokens.textPrimaryLight,
        textSecondary = ColorTokens.textSecondaryLight,
        textTertiary = ColorTokens.textTertiaryLight,
        sidebarItemActive = ColorTokens.sidebarItemActiveLight,
        surface100 = ColorTokens.surfaceLight100;

  const DevLensColorExtension.dark()
      : sidebar = ColorTokens.sidebarDark,
        border = ColorTokens.borderDark,
        textPrimary = ColorTokens.textPrimaryDark,
        textSecondary = ColorTokens.textSecondaryDark,
        textTertiary = ColorTokens.textTertiaryDark,
        sidebarItemActive = ColorTokens.sidebarItemActiveDark,
        surface100 = ColorTokens.surfaceDark100;

  final Color sidebar;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color sidebarItemActive;
  final Color surface100;

  @override
  DevLensColorExtension copyWith({
    Color? sidebar,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? sidebarItemActive,
    Color? surface100,
  }) {
    return DevLensColorExtension(
      sidebar: sidebar ?? this.sidebar,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      sidebarItemActive: sidebarItemActive ?? this.sidebarItemActive,
      surface100: surface100 ?? this.surface100,
    );
  }

  @override
  DevLensColorExtension lerp(DevLensColorExtension? other, double t) {
    if (other is! DevLensColorExtension) return this;
    return DevLensColorExtension(
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      sidebarItemActive:
          Color.lerp(sidebarItemActive, other.sidebarItemActive, t)!,
      surface100: Color.lerp(surface100, other.surface100, t)!,
    );
  }
}
