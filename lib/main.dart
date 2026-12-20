import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:video_compressor/core/constants/app_constants.dart';
import 'package:video_compressor/core/constants/app_theme.dart';
import 'package:video_compressor/presentation/screens/compress_video_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Android draws apps behind the system bars from version 15: do the same on
  // older phones, so the app looks alike everywhere.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Android's own photo picker hands over only the chosen video, so the app
  // needs no permission to look through the gallery.
  final picker = ImagePickerPlatform.instance;
  if (picker is ImagePickerAndroid) picker.useAndroidPhotoPicker = true;

  runApp(const VideoCompressorApp());
}

class VideoCompressorApp extends StatelessWidget {
  const VideoCompressorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const CompressVideoScreen(),
    );
  }
}
