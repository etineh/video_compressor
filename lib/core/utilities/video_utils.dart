import 'dart:math' as math;

/// The sizes on offer, described by what each one is for.
enum CompressLevel {
  small('Small', 'Best for sharing on data', 480, 640),
  medium('Medium', 'Balanced', 540, 960),
  high('High', 'Keeps more detail', 720, 1280);

  const CompressLevel(this.label, this.blurb, this.minorBound, this.majorBound);

  final String label;
  final String blurb;

  /// The most the picture's shorter and longer side may measure.
  final int minorBound;
  final int majorBound;
}

/// What one level asks the encoder for, and what should come out.
class CompressPlan {
  final CompressLevel level;

  /// The shorter side of the new picture: the "360" in 360p.
  final int minor;
  final int major;
  final int videoBitrate;

  /// Null when the video doesn't say how long it is.
  final int? expectedBytes;

  /// False when the result would be about as big as the original, or bigger.
  final bool saves;

  const CompressPlan({
    required this.level,
    required this.minor,
    required this.major,
    required this.videoBitrate,
    required this.expectedBytes,
    required this.saves,
  });
}

class VideoUtils {
  /// Clear for speech and music. Left alone, the encoder spends 3 to 5 times this.
  static const int audioBitrate = 128000;

  /// Bits per pixel per second at full quality, 30 frames a second.
  static const double _fullBitsPerPixel = 4.2;

  /// Measured on a phone: asked for less than this, the encoder still spends it.
  static const double _floorBitsPerPixel = 3.6;

  static const int _minVideoBitrate = 250000;

  /// One plan per level for a video of this shape, length and size.
  static List<CompressPlan> plansFor({
    required int width,
    required int height,
    required double seconds,
    required int bytes,
  }) {
    final plans = <CompressPlan>[];
    for (final level in CompressLevel.values) {
      final (minor, major) = outputSizeFor(
        width,
        height,
        level.minorBound,
        level.majorBound,
      );
      // Pictures are never enlarged, so a small video can come out the same at
      // two levels: offer that size once.
      if (plans.isNotEmpty && plans.last.minor == minor) continue;

      final pixels = minor * major;
      var bitrate = pixels * _fullBitsPerPixel;
      if (seconds > 0) {
        // More than the source carries would add bytes, not detail.
        bitrate = math.min(bitrate, bytes * 8 / seconds - audioBitrate);
      }
      final request = math.max(bitrate, _minVideoBitrate.toDouble()).round();
      final spent = math.max(request.toDouble(), pixels * _floorBitsPerPixel);
      final expected = seconds > 0
          ? ((spent + audioBitrate) * seconds / 8).round()
          : null;

      plans.add(
        CompressPlan(
          level: level,
          minor: minor,
          major: major,
          videoBitrate: request,
          expectedBytes: expected,
          saves: expected == null || expected < bytes * 0.95,
        ),
      );
    }
    return plans;
  }

  /// The picture's new shorter and longer side: shrunk to fit, never enlarged.
  static (int, int) outputSizeFor(
    int width,
    int height,
    int minorBound,
    int majorBound,
  ) {
    final minor = math.min(width, height);
    final major = math.max(width, height);
    final scale = math.min(minorBound / minor, majorBound / major);
    if (scale >= 1) return (minor, major);
    return ((minor * scale).round(), (major * scale).round());
  }

  /// How much smaller [output] is than [source], as a whole percentage.
  static int percentSmaller(int source, int output) =>
      ((1 - output / source) * 100).round().clamp(0, 99);

  /// How long is left, judged by the pace so far. Null until that means something.
  static Duration? timeLeft(Duration elapsed, double percent) {
    if (elapsed.inSeconds < 3 || percent < 5 || percent >= 100) return null;
    return elapsed * ((100 - percent) / percent);
  }

  static String formatSize(int bytes) {
    const mb = 1024 * 1024;
    if (bytes >= 1000 * mb) {
      return '${(bytes / (1024 * mb)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 10 * mb) return '${(bytes / mb).round()} MB';
    if (bytes >= mb / 10) return '${(bytes / mb).toStringAsFixed(1)} MB';
    return '${math.max(1, (bytes / 1024).round())} KB';
  }

  static String formatDuration(double seconds) {
    final total = math.max(1, seconds.round());
    if (total < 60) return '${total}s';
    final (hours, minutes, rest) = (total ~/ 3600, total ~/ 60 % 60, total % 60);
    if (hours > 0) return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
    return rest == 0 ? '${minutes}m' : '${minutes}m ${rest}s';
  }
}
