import 'package:flutter/material.dart';
import 'package:video_compressor/core/constants/app_colors.dart';

extension ThemeExtensions on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Text and icons: black on light, white on dark.
  Color get blackWhite => Theme.of(this).colorScheme.onSurface;

  /// Secondary text, still dark enough to read easily.
  Color get softText => blackWhite.withValues(alpha: 0.72);

  Color get cardColor => Theme.of(this).colorScheme.surface;
  Color get blue => Theme.of(this).colorScheme.primary;
  Color get line => blackWhite.withValues(alpha: 0.16);

  Color get green => isDark ? AppColors.greenDark : AppColors.greenLight;
  Color get amber => isDark ? AppColors.amberDark : AppColors.amberLight;
  Color get red => isDark ? AppColors.redDark : AppColors.redLight;
}
