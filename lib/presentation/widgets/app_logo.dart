import 'package:flutter/material.dart';
import 'package:video_compressor/core/constants/app_constants.dart';

/// The app's logo with rounded corners. The name is always next to it, so
/// screen readers skip the picture.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        AppConstants.logo,
        width: size,
        height: size,
        excludeFromSemantics: true,
      ),
    );
  }
}
