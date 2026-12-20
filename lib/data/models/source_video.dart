import 'dart:io';
import 'dart:typed_data';

import 'package:video_compress/video_compress.dart';

/// The picked video, as it read when it was opened.
class SourceVideo {
  final File file;
  final int bytes;
  final double seconds;
  final int width;
  final int height;
  final Uint8List? thumbnail;

  const SourceVideo({
    required this.file,
    required this.bytes,
    required this.seconds,
    required this.width,
    required this.height,
    this.thumbnail,
  });

  /// Null when the phone can't read [file] as a video.
  static Future<SourceVideo?> read(File file) async {
    final info = await VideoCompress.getMediaInfo(file.path);
    final width = info?.width ?? 0;
    final height = info?.height ?? 0;
    if (width <= 0 || height <= 0) return null;
    return SourceVideo(
      file: file,
      bytes: await file.length(),
      seconds: (info?.duration ?? 0) / 1000,
      width: width,
      height: height,
      thumbnail: await VideoCompress.getByteThumbnail(file.path, quality: 80),
    );
  }
}
