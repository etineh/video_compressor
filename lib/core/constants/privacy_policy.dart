/// The policy shown in the app. play_store/privacy-policy.html carries the same
/// words, and a test fails if the two drift apart. That page is also online, at
/// penpus.com/video-compressor/privacy/: change all three together.
class PrivacyPolicy {
  static const String updated = 'Effective 17 December 2026';

  static const String intro =
      'This policy covers Penpus Video Compressor, an Android app made by '
      'Penpus Tech Limited. In short: your videos stay on your phone, and the '
      'app collects nothing about you.';

  static const List<(String, String)> sections = [
    (
      'What we collect',
      'Nothing. The app has no accounts, no ads and no tracking. It does not '
          'ask Android for internet access, so it cannot send your videos, or '
          'anything about you, to us or to anyone else.',
    ),
    (
      'Your videos',
      "You choose a video with Android's own picker, and the app opens only the "
          'video you choose. It makes a smaller copy on your phone. Your '
          'original video is never changed or deleted.',
    ),
    (
      'Copies kept on your phone',
      'While you use it, the app keeps a working copy of the video you chose, '
          'the smaller version, and a copy of the last video you shared. They '
          "sit in the app's private storage, which other apps cannot open. They "
          'are deleted the next time the app starts, or when you uninstall it.',
    ),
    (
      'Saving and sharing',
      'When you tap Save, the smaller video goes to your gallery and stays '
          'there until you delete it. When you tap Share, it goes to the app '
          "you pick, and that app's own privacy policy applies. On Android 10 "
          'and older, your phone asks for storage permission before the first '
          'save. The app uses it only to save your video.',
    ),
    (
      'Google Play',
      'Google Play gives us general figures such as the number of installs, '
          'and crash reports from people who chose to share them with Google. '
          "Your videos are never part of these. Google's own privacy policy "
          'covers them.',
    ),
    (
      'Children',
      'The app is not aimed at children, and it collects nothing from anyone '
          'of any age.',
    ),
    (
      'Changes',
      'If this policy changes, the new version will appear here with a new '
          'date.',
    ),
    ('Contact', 'Questions? Write to us at support@penpus.com.'),
  ];
}
