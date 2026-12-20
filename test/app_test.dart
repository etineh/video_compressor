import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_compressor/core/constants/privacy_policy.dart';
import 'package:video_compressor/main.dart';

void main() {
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (_) async => <String, dynamic>{
        'appName': 'Video Compressor',
        'packageName': 'com.example',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
  });

  testWidgets('opens on the picker', (tester) async {
    await tester.pumpWidget(const VideoCompressorApp());
    await tester.pumpAndSettle();

    expect(find.text('Choose a video'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('About leads to the whole privacy policy', (tester) async {
    tester.view.physicalSize = const Size(1080, 12000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VideoCompressorApp());
    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.0.0 · by Penpus'), findsOneWidget);

    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    for (final (title, body) in PrivacyPolicy.sections) {
      expect(find.text(title), findsOneWidget);
      expect(find.text(body), findsOneWidget);
    }
  });

  testWidgets('fits a small phone with very large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const VideoCompressorApp());
    await tester.pumpAndSettle();

    // An overflowing row or column would have thrown by now.
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets('meets the contrast and tap size rules in $brightness', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(const VideoCompressorApp());
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
