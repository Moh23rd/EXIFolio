/// Facts about the app for the About section. Keep [appVersion] in step with
/// `version` in `pubspec.yaml`.
abstract final class AppInfo {
  static const name = 'EXIFolio';
  static const version = '0.6.0';
  static const build = 6;

  static const summary =
      'EXIFolio reads the camera, lens, settings, date and place from a photo, '
      'then sets them in a paper frame you can save and post.';

  static const privacy =
      'Your photos never leave the phone. There is no account, no server, '
      'no ad and no analytics.';

  static const credits =
      'Plus Jakarta Sans by Tokotype, under the SIL Open Font License. The '
      'frame templates use Instrument Serif and Instrument Sans by Rodrigo '
      'Fuenzalida, also under the SIL Open Font License.';

  static const stack = 'Flutter 3.50 · Dart 3.14 · Android 7.0 and newer';

  static String get versionLabel => 'Version $version ($build)';
}
