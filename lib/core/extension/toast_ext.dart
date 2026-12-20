import 'package:flutter/material.dart';
import 'package:video_compressor/core/constants/app_colors.dart';
import 'package:video_compressor/presentation/widgets/custom_text_wg.dart';

extension ToastExtensions on BuildContext {
  void toastSuccess(String message) =>
      _toast(message, Icons.check_circle, AppColors.toastSuccess);

  void toastError(String message) =>
      _toast(message, Icons.error, AppColors.toastError, seconds: 5);

  void toastInfo(String message) =>
      _toast(message, Icons.info, AppColors.toastInfo);

  void _toast(String message, IconData icon, Color color, {int seconds = 3}) {
    ScaffoldMessenger.of(this)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: seconds),
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: CustomText(text: message, color: Colors.white),
              ),
            ],
          ),
        ),
      );
  }

  /// Asks before doing something. True only when [action] was tapped.
  Future<bool> confirm({
    required String title,
    required String message,
    required String action,
    required String cancel,
  }) async {
    final answer = await showDialog<bool>(
      context: this,
      builder: (context) => AlertDialog(
        title: CustomText(text: title, textSize: 18, shouldBold: true),
        content: CustomText(text: message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return answer ?? false;
  }
}
