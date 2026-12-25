/// Facts about the app for the About section. Keep [version] in step with
/// `version` in `pubspec.yaml`.
abstract final class AppInfo {
  static const name = 'EXIFolio';
  static const version = '1.0.6';
  static const build = 14;

  /// The CI build of this APK: the GitHub run number, from
  /// `--dart-define=EXIFOLIO_RELEASE`. A local build is 0.
  static const release = int.fromEnvironment(
    'EXIFOLIO_RELEASE',
    defaultValue: 0,
  );

  static const summary =
      'EXIFolio reads the camera, lens, settings, date and place from a photo, '
      'then sets them in a paper frame you can save and post.';

  static const privacy =
      'Your photos never leave the phone. There is no account, no ad and no '
      'analytics. The app checks GitHub for updates, and the maker page loads '
      'a public photo list and preview images from GitHub and Pexels. Unsaved '
      'work reminders stay on the phone. A bug report leaves the phone only '
      'when you send it.';

  static const credits =
      'Plus Jakarta Sans by Tokotype, under the SIL Open Font License. The '
      'frame templates use Instrument Serif, Instrument Sans, Newsreader, DM '
      'Sans, Inter, Geist Mono, Cormorant Garamond, IBM Plex Mono, Space Mono, '
      'Oswald, Archivo, JetBrains Mono, Indie Flower and Sacramento, under the '
      'SIL Open Font License.';

  static const stack = 'Flutter 3.50 · Dart 3.14 · Android 7.0 and newer';

  static String get versionLabel => 'Version $version ($build)';
}
