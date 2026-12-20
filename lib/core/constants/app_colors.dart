import 'package:flutter/material.dart';

class AppColors {
  static const Color appBlue = Color(0xFF2563EB);

  /// The same blue for text and icons on a dark card, where [appBlue] is too dull.
  static const Color blueOnDark = Color(0xFF7CB0FF);

  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF141B2A);
  static const Color textLight = Color(0xFF111827);
  static const Color textDark = Color(0xFFF5F5F5);

  // One shade per theme, each readable as text on its own card.
  static const Color greenLight = Color(0xFF15742F);
  static const Color greenDark = Color(0xFF4ADE80);
  static const Color amberLight = Color(0xFF9A4B06);
  static const Color amberDark = Color(0xFFFFB74D);
  static const Color redLight = Color(0xFFC62828);
  static const Color redDark = Color(0xFFFF8A80);

  // Toast backgrounds: white text sits on all of them.
  static const Color toastSuccess = Color(0xFF15742F);
  static const Color toastError = Color(0xFFC62828);
  static const Color toastInfo = Color(0xFF1D4ED8);
}
