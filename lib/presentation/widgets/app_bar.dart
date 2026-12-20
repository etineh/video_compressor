import 'package:flutter/material.dart';
import 'package:video_compressor/core/constants/app_theme.dart';
import 'package:video_compressor/core/extension/theme_ext.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  /// Sits on the left, where other pages have the back arrow.
  final Widget? leading;
  final List<Widget>? actions;

  /// White on black, for the video player.
  final bool onBlack;

  const CustomAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.onBlack = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final color = onBlack ? Colors.white : context.blackWhite;
    return AppBar(
      backgroundColor: onBlack ? Colors.black : context.cardColor,
      systemOverlayStyle: AppTheme.overlay(isDark: onBlack || context.isDark),
      iconTheme: IconThemeData(color: color),
      actionsIconTheme: IconThemeData(color: color),
      centerTitle: true,
      leading: leading,
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: actions,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: onBlack ? Colors.black : context.line,
        ),
      ),
    );
  }
}
