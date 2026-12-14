import 'package:exifframe/services/app_updater.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _release({
  String tag = 'v0.6.0',
  List<String> assets = const ['EXIFolio.apk', 'notes.txt'],
}) => {
  'tag_name': tag,
  'body': 'The frame tools and a faster editor.',
  'html_url': 'https://github.com/Moh23rd/EXIFolio/releases/tag/$tag',
  'assets': [
    for (final name in assets)
      {'name': name, 'browser_download_url': 'https://example.com/$name'},
  ],
};

void main() {
  test('reads the version and the APK of a release', () {
    final update = AppUpdate.fromLatestRelease(_release());
    expect(update, isNotNull);
    expect(update!.version, '0.6.0');
    expect(update.apkUrl, 'https://example.com/EXIFolio.apk');
    expect(update.notes, contains('frame tools'));
  });

  test('picks the update APK out of a list of assets', () {
    final update = AppUpdate.fromLatestRelease(
      _release(
        assets: [
          'EXIFolio-arm64-v8a.apk',
          'EXIFolio-armeabi-v7a.apk',
          'EXIFolio-x86_64.apk',
          'EXIFolio.apk',
        ],
      ),
    );
    expect(update!.apkUrl, 'https://example.com/EXIFolio.apk');

    final older = AppUpdate.fromLatestRelease(
      _release(assets: ['app-arm64-v8a-release.apk', 'app-release.apk']),
    );
    expect(older!.apkUrl, 'https://example.com/app-release.apk');
  });

  test('the device APKs alone are not an update', () {
    final update = AppUpdate.fromLatestRelease(
      _release(
        assets: [
          'EXIFolio-arm64-v8a.apk',
          'EXIFolio-armeabi-v7a.apk',
          'EXIFolio-x86_64.apk',
          'notes.txt',
        ],
      ),
    );
    expect(update, isNull);
  });

  test('a release with no APK is not an update', () {
    expect(
      AppUpdate.fromLatestRelease(_release(assets: ['notes.txt'])),
      isNull,
    );
    expect(AppUpdate.fromLatestRelease({'tag_name': 'v0.6.0'}), isNull);
    expect(AppUpdate.fromLatestRelease('not a release'), isNull);
  });

  test('compares versions by number, not by text', () {
    expect(isNewerVersion('0.10.0', '0.9.9'), isTrue);
    expect(isNewerVersion('0.6.0', '0.6.0'), isFalse);
    expect(isNewerVersion('v0.6.1', '0.6.0'), isTrue);
    expect(isNewerVersion('0.5.9', '0.6.0'), isFalse);
    expect(isNewerVersion('1.0', '0.9.9'), isTrue);
    expect(isNewerVersion('latest', '0.6.0'), isFalse);
  });

  test('cuts a tag down to its version', () {
    expect(normalizeVersion('v0.7.2'), '0.7.2');
    expect(normalizeVersion('0.7.2+12'), '0.7.2');
    expect(normalizeVersion('V1.0.0'), '1.0.0');
  });
}
