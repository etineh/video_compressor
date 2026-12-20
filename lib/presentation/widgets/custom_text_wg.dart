import 'package:flutter/material.dart';
import 'package:video_compressor/core/extension/theme_ext.dart';

class CustomText extends StatelessWidget {
  final String text;
  final double textSize;
  final Color? color;
  final bool shouldBold;
  final bool shouldCentre;
  final double? lineHeight;

  const CustomText({
    super.key,
    required this.text,
    this.textSize = 14,
    this.color,
    this.shouldBold = false,
    this.shouldCentre = false,
    this.lineHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: shouldCentre ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        fontSize: textSize,
        height: lineHeight,
        color: color ?? context.blackWhite,
        fontWeight: shouldBold ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
