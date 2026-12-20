import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_compressor/core/constants/app_constants.dart';

/// The app's own temporary copies: the picked video, the smaller one, and
/// whatever was shared. The privacy policy says when each is deleted, so keep
/// the two in step.
class WorkFiles {
  static Future<Directory> _sourceFolder() => _folder('compress_work');

  /// Where the compressor writes: Utility.folder in packages/video_compress.
  static Future<Directory> _outputFolder() => _folder('video_compress');

  static Future<Directory> _folder(String name) async =>
      Directory(p.join((await getApplicationSupportDirectory()).path, name));

  /// Takes over a picked video and drops the one before it.
  ///
  /// The picker leaves its copy in the cache, which some phones empty while the
  /// app is still open. This folder is left alone.
  static Future<File> take(File picked) async {
    await clearVideos();
    final folder = await (await _sourceFolder()).create(recursive: true);
    final target = p.join(folder.path, 'source${p.extension(picked.path)}');
    try {
      // Same storage, so this is instant and needs no extra space.
      return await picked.rename(target);
    } on FileSystemException {
      final copy = await picked.copy(target);
      await _delete(picked);
      return copy;
    }
  }

  /// Gives a finished video a name people will recognise in their gallery.
  static Future<File> nameOutput(File produced) {
    final stamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    return produced.rename(
      p.join(produced.parent.path, '${AppConstants.filePrefix}_$stamp.mp4'),
    );
  }

  static Future<void> clearOutput() async => _delete(await _outputFolder());

  static Future<void> clearVideos() async {
    await _delete(await _sourceFolder());
    await clearOutput();
  }

  /// What the picker and the share sheet left behind. Only at launch: until
  /// then another app may still be reading a shared video.
  static Future<void> clearCache() async {
    await for (final entry in (await getTemporaryDirectory()).list()) {
      await _delete(entry);
    }
  }

  static Future<void> _delete(FileSystemEntity entry) async {
    try {
      if (await entry.exists()) await entry.delete(recursive: true);
    } on FileSystemException catch (e) {
      debugPrint('WorkFiles: could not delete ${entry.path}: $e');
    }
  }
}
