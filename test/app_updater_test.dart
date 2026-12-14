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

  test('takes the full APK when the phone type is unknown', () {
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

  test('takes the APK for the processor type of the phone', () {
    final assets = [
      'EXIFolio-arm64-v8a.apk',
      'EXIFolio-armeabi-v7a.apk',
      'EXIFolio-x86_64.apk',
      'EXIFolio.apk',
    ];
    String? url(List<String> abis) => AppUpdate.fromLatestRelease(
      _release(assets: assets),
      abis: abis,
    )!.apkUrl;

    expect(
      url(['arm64-v8a', 'armeabi-v7a']),
      'https://example.com/EXIFolio-arm64-v8a.apk',
    );
    expect(
      url(['armeabi-v7a']),
      'https://example.com/EXIFolio-armeabi-v7a.apk',
    );
    expect(url(['x86_64', 'x86']), 'https://example.com/EXIFolio-x86_64.apk');

    final older = AppUpdate.fromLatestRelease(
      _release(assets: ['app-arm64-v8a-release.apk', 'app-release.apk']),
      abis: ['arm64-v8a'],
    );
    expect(older!.apkUrl, 'https://example.com/app-arm64-v8a-release.apk');
  });

  test('uses the full APK when the release has no APK for the phone', () {
    final update = AppUpdate.fromLatestRelease(
      _release(assets: ['EXIFolio-x86_64.apk', 'EXIFolio.apk']),
      abis: ['arm64-v8a', 'armeabi-v7a'],
    );
    expect(update!.apkUrl, 'https://example.com/EXIFolio.apk');
  });

  test('the device APKs alone are not an update', () {
    final assets = [
      'EXIFolio-arm64-v8a.apk',
      'EXIFolio-armeabi-v7a.apk',
      'EXIFolio-x86_64.apk',
      'notes.txt',
    ];
    expect(AppUpdate.fromLatestRelease(_release(assets: assets)), isNull);

    final forPhone = AppUpdate.fromLatestRelease(
      _release(assets: assets),
      abis: ['arm64-v8a'],
    );
    expect(forPhone!.apkUrl, 'https://example.com/EXIFolio-arm64-v8a.apk');
  });

  test('a release with no APK is not an update', () {
    expect(
      AppUpdate.fromLatestRelease(_release(assets: ['notes.txt'])),
      isNull,
    );
    expect(AppUpdate.fromLatestRelease({'tag_name': 'v0.6.0'}), isNull);
    expect(AppUpdate.fromLatestRelease('not a release'), isNull);
  });

  test('finds a rebuild of the same version', () {
    expect(isNewerBuild('1.0.2', '1.0.2', 143, 141), isTrue);
    expect(isNewerBuild('v1.0.2', '1.0.2', 143, 143), isFalse);
    expect(isNewerBuild('1.0.2', '1.0.2', 141, 143), isFalse);
    expect(isNewerBuild('1.0.2', '1.0.2', null, 0), isFalse);
    expect(isNewerBuild('1.0.3', '1.0.2', 500, 0), isFalse);
  });

  test('reads the build number from the release version file', () {
    expect(releaseNumber('1.0.2 143\n'), 143);
    expect(releaseNumber('143'), 143);
    expect(releaseNumber('1.0.2\n144'), 144);
    expect(releaseNumber('1.0.2'), isNull);
    expect(releaseNumber(''), isNull);
  });

  test('keeps the APK when the release also holds version.txt', () {
    final update = AppUpdate.fromLatestRelease(
      _release(assets: ['EXIFolio.apk', 'version.txt']),
      release: 143,
    );
    expect(update!.apkUrl, 'https://example.com/EXIFolio.apk');
    expect(update.release, 143);
    expect(update.rebuilt, isFalse);
    expect(update.asRebuild(144).rebuilt, isTrue);
    expect(update.asRebuild(144).release, 144);
  });

  test('finds the version file in the release assets', () {
    final assets = [
      {'name': 'EXIFolio.apk', 'browser_download_url': 'https://a/APK'},
      {'name': 'version.txt', 'browser_download_url': 'https://a/v'},
    ];
    expect(AppUpdate.assetUrl(assets, 'version.txt'), 'https://a/v');
    expect(AppUpdate.assetUrl(assets, 'notes.txt'), isNull);
    expect(AppUpdate.assetUrl('nope', 'version.txt'), isNull);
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
