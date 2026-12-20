import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_compressor/core/constants/app_constants.dart';
import 'package:video_compressor/core/constants/privacy_policy.dart';

void main() {
  test('the app and the web page carry the same privacy policy', () {
    final page = File('play_store/privacy-policy.html').readAsStringSync();
    final main = page.substring(page.indexOf('<main>'));
    final web = main
        .replaceAll(RegExp('<[^>]+>'), '')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    expect(web, [
      'Privacy policy',
      'Penpus Video Compressor for Android',
      PrivacyPolicy.updated,
      PrivacyPolicy.intro,
      for (final (title, body) in PrivacyPolicy.sections) ...[title, body],
    ]);
  });

  test('the policy gives the same contact address as the About screen', () {
    expect(
      PrivacyPolicy.sections.last.$2,
      contains(AppConstants.supportEmail),
    );
  });
}
