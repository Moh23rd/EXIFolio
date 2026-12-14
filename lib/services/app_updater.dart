import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../app_info.dart';
import 'temp_storage.dart';

/// A newer build of the app, as the GitHub release describes it.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.pageUrl,
    this.release,
    this.rebuilt = false,
  });

  /// The release version with no `v` and no build number, for example `0.6.0`.
  final String version;
  final String notes;
  final String apkUrl;
  final String pageUrl;

  /// The CI build number of the release, from its `version.txt`. Null when
  /// the release has no such file.
  final int? release;

  /// True when the release has the version of this app but a later build, so
  /// it is a rebuild of the same version, not a new version.
  final bool rebuilt;

  /// The same update, marked as a rebuild of [build].
  AppUpdate asRebuild(int build) => AppUpdate(
    version: version,
    notes: notes,
    apkUrl: apkUrl,
    pageUrl: pageUrl,
    release: build,
    rebuilt: true,
  );

  /// Reads the `latest` release of the public repository. [abis] are the
  /// processor types of the phone, best first. A release without an APK that
  /// fits the phone is not an update, so it gives null. [release] is the CI
  /// build number that the release's `version.txt` gives.
  static AppUpdate? fromLatestRelease(
    Object? json, {
    List<String> abis = const [],
    int? release,
  }) {
    if (json is! Map) return null;
    final tag = json['tag_name'];
    if (tag is! String || tag.trim().isEmpty) return null;
    final apkUrl = _apkUrl(json['assets'], abis);
    if (apkUrl == null) return null;
    final notes = json['body'];
    final page = json['html_url'];
    return AppUpdate(
      version: normalizeVersion(tag),
      notes: notes is String ? notes : '',
      apkUrl: apkUrl,
      pageUrl: page is String ? page : '',
      release: release,
    );
  }

  /// The download link of a release file called [name], or null.
  static String? assetUrl(Object? assets, String name) {
    if (assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map) continue;
      final url = asset['browser_download_url'];
      if (asset['name'] == name && url is String) return url;
    }
    return null;
  }

  /// The download link of the update APK, if the release has one.
  ///
  /// A phone that installed one of the small processor APKs holds a higher
  /// Android build number than the full APK carries. Android then refuses the
  /// full APK as a downgrade and says "App not installed". So this takes the
  /// APK that matches the phone's processor first. The full APK is the
  /// fallback, for a phone or a release without a matching file.
  static String? _apkUrl(Object? assets, List<String> abis) {
    if (assets is! List) return null;
    String? universal;
    final deviceApks = <String, String>{};
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is! String || url is! String) continue;
      final lower = name.toLowerCase();
      if (!lower.endsWith('.apk')) continue;
      if (lower == 'exifolio.apk' || lower == 'app-release.apk') {
        universal ??= url;
        continue;
      }
      for (final abi in _deviceAbis) {
        if (lower == 'exifolio-$abi.apk' || lower == 'app-$abi-release.apk') {
          deviceApks.putIfAbsent(abi, () => url);
        }
      }
    }
    for (final abi in abis) {
      final url = deviceApks[abi];
      if (url != null) return url;
    }
    return universal;
  }

  /// The processor types that a release can have an APK for. An asset with
  /// another type is ignored: it would not fit this phone.
  static const _deviceAbis = ['arm64-v8a', 'armeabi-v7a', 'x86_64', 'x86'];
}

/// A failed update check or download. The text is for the log: the screens
/// show their own short message.
class AppUpdateException implements Exception {
  const AppUpdateException(this.message);

  final String message;

  @override
  String toString() => 'AppUpdateException: $message';
}

/// Cuts a release tag down to its version: `v0.6.0` gives `0.6.0`.
String normalizeVersion(String tag) {
  var text = tag.trim();
  if (text.startsWith('v') || text.startsWith('V')) text = text.substring(1);
  final plus = text.indexOf('+');
  if (plus >= 0) text = text.substring(0, plus);
  return text;
}

/// True when [candidate] is a later version than [current]. A wrong or missing
/// number counts as not newer.
bool isNewerVersion(String candidate, String current) {
  final left = _versionParts(candidate);
  final right = _versionParts(current);
  if (left == null || right == null) return false;
  final length = left.length > right.length ? left.length : right.length;
  for (var index = 0; index < length; index++) {
    final a = index < left.length ? left[index] : 0;
    final b = index < right.length ? right[index] : 0;
    if (a != b) return a > b;
  }
  return false;
}

bool _sameVersion(String candidate, String current) =>
    normalizeVersion(candidate) == normalizeVersion(current);

/// True when a release has the same version as the app but a later build.
/// A release with no `version.txt` gives false, as does an older build.
bool isNewerBuild(
  String releaseVersion,
  String current,
  int? releaseBuild,
  int currentBuild,
) =>
    _sameVersion(releaseVersion, current) &&
    releaseBuild != null &&
    releaseBuild > currentBuild;

/// The CI build number in a `version.txt`, for example `1.0.2 143` or `143`.
/// A file with no number gives null.
int? releaseNumber(String text) {
  for (final word in text.trim().split(RegExp(r'\s+')).reversed) {
    final number = int.tryParse(word);
    if (number != null && number >= 0) return number;
  }
  return null;
}

List<int>? _versionParts(String version) {
  final text = normalizeVersion(version);
  if (text.isEmpty) return null;
  final parts = text.split('.');
  final numbers = <int>[];
  for (final part in parts) {
    final number = int.tryParse(part);
    if (number == null) return null;
    numbers.add(number);
  }
  return numbers;
}

/// Finds, downloads and starts the install of a new build from the public
/// GitHub releases.
///
/// The release APK uses the same signing key as the installed app, so Android
/// accepts it as an update in place. The app downloads the APK for the phone's
/// processor type when the release has one, because that file has a higher
/// Android build number than the full APK. Android always asks the user to
/// allow installs from EXIFolio the first time; the app cannot skip that
/// prompt. A silent install needs Google Play or a device owner.
class AppUpdater {
  const AppUpdater();

  static const feedUrl =
      'https://api.github.com/repos/Moh23rd/EXIFolio/releases/latest';
  static const folderName = 'exiffolio_update';
  static const MethodChannel channel = MethodChannel('app.exifframe/updater');

  /// True after the app showed the update popup once this run, so it does not
  /// come back on every return to the home screen.
  static bool prompted = false;

  /// The newer release, or null when this build is current.
  ///
  /// Throws [AppUpdateException] when the check cannot run: no network, no
  /// release yet, or a reply the app cannot read.
  Future<AppUpdate?> check() async {
    if (!Platform.isAndroid) return null;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(Uri.parse(feedUrl));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'EXIFolio ${AppInfo.version}',
      );
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw const AppUpdateException('The update server did not answer.');
      }
      final body = await response.transform(utf8.decoder).join();
      final feed = jsonDecode(body);
      final update = AppUpdate.fromLatestRelease(
        feed,
        abis: await _supportedAbis(),
      );
      if (update == null) {
        throw const AppUpdateException('The release has no APK.');
      }
      if (isNewerVersion(update.version, AppInfo.version)) return update;
      // The same version can be rebuilt and published again. The release then
      // keeps its tag, and a small version.txt holds the new CI build number,
      // so the phone can tell the two builds apart. Old releases have no such
      // file: for them, the version number is the only test.
      if (!_sameVersion(update.version, AppInfo.version)) return null;
      final buildUrl = AppUpdate.assetUrl(
        feed is Map ? feed['assets'] : null,
        'version.txt',
      );
      if (buildUrl == null) return null;
      final build = await _releaseNumber(client, buildUrl);
      if (!isNewerBuild(
        update.version,
        AppInfo.version,
        build,
        AppInfo.release,
      )) {
        return null;
      }
      return update.asRebuild(build!);
    } on AppUpdateException {
      rethrow;
    } on Object catch (error) {
      throw AppUpdateException('The update check failed: $error');
    } finally {
      client.close(force: true);
    }
  }

  /// The build number in the release's `version.txt`, or null when the file
  /// is missing or unreadable. A failed read must not fail the update check.
  Future<int?> _releaseNumber(HttpClient client, String url) async {
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'EXIFolio ${AppInfo.version}',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      return releaseNumber(await response.transform(utf8.decoder).join());
    } on Object {
      return null;
    }
  }

  /// The processor types of the phone, best first. An old build with no such
  /// method gives an empty list, and the update then uses the full APK.
  Future<List<String>> _supportedAbis() async {
    if (!Platform.isAndroid) return const [];
    try {
      final abis = await channel.invokeMethod<List<Object?>>('supportedAbis');
      return [
        for (final abi in abis ?? const <Object?>[])
          if (abi is String) abi,
      ];
    } on Object {
      return const [];
    }
  }

  /// Downloads the update APK to the app cache. It stays there until the next
  /// start, so a cancelled install leaves nothing behind for long.
  Future<File> download(
    AppUpdate update, {
    void Function(int received, int total)? onProgress,
  }) async {
    final folder = await _downloadFolder();
    // One APK at a time. A file from an earlier attempt, or from a release the
    // user left on the shelf, must not stack up in the cache.
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final file = File('${folder.path}/EXIFolio-${update.version}.apk');
    final partial = File('${file.path}.part');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(update.apkUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'EXIFolio');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw const AppUpdateException('The APK download did not start.');
      }
      final total = response.contentLength;
      var received = 0;
      final sink = partial.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
      } finally {
        await sink.close();
      }
      if (await file.exists()) await file.delete();
      return await partial.rename(file.path);
    } on AppUpdateException {
      rethrow;
    } on Object catch (error) {
      throw AppUpdateException('The APK download failed: $error');
    } finally {
      client.close(force: true);
      if (await partial.exists()) {
        try {
          await partial.delete();
        } on Object {
          // A cache clean is best effort.
        }
      }
    }
  }

  /// True when Android lets this app open the package installer.
  Future<bool> canInstall() async {
    if (!Platform.isAndroid) return false;
    try {
      return await channel.invokeMethod<bool>('canInstall') ?? false;
    } on Object {
      return false;
    }
  }

  /// Opens the phone setting where the user allows installs from EXIFolio.
  Future<void> allowInstalls() async {
    if (!Platform.isAndroid) return;
    try {
      await channel.invokeMethod<void>('requestInstall');
    } on Object {
      // The user can still allow the app in the phone settings.
    }
  }

  /// Opens the Android installer for a downloaded APK.
  Future<void> install(File apk) async {
    await channel.invokeMethod<bool>('install', {'path': apk.path});
  }

  /// Removes an update APK left from a past run, including one whose install
  /// the user cancelled.
  static Future<void> cleanDownloads() async {
    try {
      final folder = await _downloadFolder();
      if (await folder.exists()) await folder.delete(recursive: true);
    } on Object {
      // A cache clean is best effort.
    }
  }

  /// The cache folder that holds a downloaded update APK.
  static Future<Directory> _downloadFolder() async =>
      Directory('${(await TempStorage.cacheDirectory()).path}/$folderName');
}
