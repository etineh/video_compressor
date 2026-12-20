import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_compressor/core/constants/app_colors.dart';

class AppTheme {
  static final ThemeData light = _theme(
    ColorScheme.fromSeed(
      seedColor: AppColors.appBlue,
      primary: AppColors.appBlue,
      surface: AppColors.cardLight,
      onSurface: AppColors.textLight,
    ),
  );

  static final ThemeData dark = _theme(
    ColorScheme.fromSeed(
      seedColor: AppColors.appBlue,
      brightness: Brightness.dark,
      primary: AppColors.blueOnDark,
      surface: AppColors.cardDark,
      onSurface: AppColors.textDark,
    ),
  );

  static ThemeData _theme(ColorScheme colors) {
    final isDark = colors.brightness == Brightness.dark;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlay(isDark: isDark),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.appBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.primary.withValues(alpha: 0.5)),
          minimumSize: const Size.fromHeight(50),
          shape: shape,
        ),
      ),
    );
  }

  /// See-through system bars, with icons that stay visible in each theme.
  static SystemUiOverlayStyle overlay({required bool isDark}) {
    final icons = isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
    );
  }
}
