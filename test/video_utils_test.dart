import 'package:flutter_test/flutter_test.dart';
import 'package:video_compressor/core/utilities/video_utils.dart';

void main() {
  const mb = 1024 * 1024;

  group('plansFor', () {
    test('a minute of 1080p gets three sizes, each bigger than the last', () {
      // 17 Mbps, what a phone records.
      final plans = VideoUtils.plansFor(
        width: 1920,
        height: 1080,
        seconds: 60,
        bytes: 17000000 * 60 ~/ 8,
      );

      expect(plans.map((plan) => plan.level), CompressLevel.values);
      expect(plans.map((plan) => plan.minor), [360, 540, 720]);
      expect(plans.map((plan) => plan.major), [640, 960, 1280]);
      expect(plans.every((plan) => plan.saves), isTrue);

      final sizes = plans.map((plan) => plan.expectedBytes!).toList();
      expect(sizes[0] / mb, closeTo(7.8, 0.3));
      expect(sizes[1] / mb, closeTo(16.5, 0.5));
      expect(sizes[2] / mb, closeTo(28.6, 0.8));
    });

    test('a portrait video is planned like a landscape one', () {
      List<CompressPlan> plans(int width, int height) => VideoUtils.plansFor(
        width: width,
        height: height,
        seconds: 30,
        bytes: 60 * mb,
      );

      expect(
        plans(1080, 1920).map((plan) => plan.expectedBytes),
        plans(1920, 1080).map((plan) => plan.expectedBytes),
      );
    });

    test('never enlarges, and offers a repeated size once', () {
      final plans = VideoUtils.plansFor(
        width: 848,
        height: 480,
        seconds: 60,
        bytes: 40 * mb,
      );

      expect(plans.map((plan) => plan.level), [
        CompressLevel.small,
        CompressLevel.medium,
      ]);
      expect((plans.last.minor, plans.last.major), (480, 848));
    });

    test('warns when a video is already small', () {
      // A forwarded clip: 848x480 at 0.8 Mbps.
      final plans = VideoUtils.plansFor(
        width: 848,
        height: 480,
        seconds: 60,
        bytes: 800000 * 60 ~/ 8,
      );

      expect(plans.any((plan) => plan.saves), isFalse);
    });

    test('never asks for more than the source carries', () {
      const source = 1500000;
      final plans = VideoUtils.plansFor(
        width: 1920,
        height: 1080,
        seconds: 60,
        bytes: source * 60 ~/ 8,
      );

      for (final plan in plans) {
        expect(
          plan.videoBitrate + VideoUtils.audioBitrate,
          lessThanOrEqualTo(source),
        );
      }
    });

    test('still works when the length is unknown', () {
      final plans = VideoUtils.plansFor(
        width: 1280,
        height: 720,
        seconds: 0,
        bytes: 10 * mb,
      );

      expect(plans, isNotEmpty);
      expect(plans.every((plan) => plan.expectedBytes == null), isTrue);
      expect(plans.every((plan) => plan.videoBitrate > 0), isTrue);
    });
  });

  test('timeLeft waits for a few seconds and a few percent', () {
    expect(VideoUtils.timeLeft(const Duration(seconds: 1), 50), isNull);
    expect(VideoUtils.timeLeft(const Duration(seconds: 10), 2), isNull);
    expect(VideoUtils.timeLeft(const Duration(seconds: 10), 100), isNull);
    expect(
      VideoUtils.timeLeft(const Duration(seconds: 10), 25),
      const Duration(seconds: 30),
    );
  });

  test('percentSmaller stays between 0 and 99', () {
    expect(VideoUtils.percentSmaller(100, 28), 72);
    expect(VideoUtils.percentSmaller(100, 130), 0);
    expect(VideoUtils.percentSmaller(1000000, 1), 99);
  });

  test('sizes read naturally', () {
    expect(VideoUtils.formatSize(300), '1 KB');
    expect(VideoUtils.formatSize(60 * 1024), '60 KB');
    expect(VideoUtils.formatSize(4 * mb + mb ~/ 2), '4.5 MB');
    expect(VideoUtils.formatSize(123 * mb), '123 MB');
    expect(VideoUtils.formatSize(1536 * mb), '1.5 GB');
  });

  test('lengths read naturally', () {
    expect(VideoUtils.formatDuration(0.2), '1s');
    expect(VideoUtils.formatDuration(42.4), '42s');
    expect(VideoUtils.formatDuration(60), '1m');
    expect(VideoUtils.formatDuration(72), '1m 12s');
    expect(VideoUtils.formatDuration(3600), '1h');
    expect(VideoUtils.formatDuration(3725), '1h 2m');
  });
}
