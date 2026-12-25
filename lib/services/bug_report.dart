import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../profile/maker_profile.dart';

/// Builds a bug report and opens it in the user's mail app or GitHub.
abstract final class BugReport {
  static const _channel = MethodChannel('app.exifframe/device');
  static const subject = 'EXIFolio bug report';

  /// The facts a report needs to be useful: app version, Android version and
  /// the phone model. No photo, file name or personal data is added.
  static Future<String> diagnostics() async {
    final parts = <String>['${AppInfo.name} ${AppInfo.versionLabel}'];
    if (AppInfo.release > 0) parts.add('CI build ${AppInfo.release}');
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final info = await _channel
            .invokeMapMethod<String, dynamic>('deviceInfo')
            .timeout(const Duration(seconds: 1));
        final release = info?['release'];
        final sdk = info?['sdk'];
        if (release is String && release.trim().isNotEmpty) {
          parts.add(
            sdk is num
                ? 'Android ${release.trim()} (API $sdk)'
                : 'Android ${release.trim()}',
          );
        }
        final maker = info?['manufacturer'];
        final model = info?['model'];
        final phone = [
          if (maker is String) maker.trim(),
          if (model is String) model.trim(),
        ].where((part) => part.isNotEmpty).join(' ');
        if (phone.isNotEmpty) parts.add(phone);
      } on Object {
        // The app still makes a useful report without the phone facts.
      }
    }
    return parts.join(' · ');
  }

  /// The full report text: what the user typed, then the app and phone facts.
  static String body({
    required String description,
    required String diagnostics,
  }) {
    return '${description.trim()}\n\n---\nApp and phone:\n$diagnostics';
  }

  static Uri emailUri({
    required String description,
    required String diagnostics,
  }) {
    return Uri(
      scheme: 'mailto',
      path: MakerProfile.email,
      queryParameters: {
        'subject': subject,
        'body': body(description: description, diagnostics: diagnostics),
      },
    );
  }

  static Uri githubUri({
    required String description,
    required String diagnostics,
  }) {
    return Uri.https('github.com', '/Moh23rd/EXIFolio/issues/new', {
      'title': subject,
      'body': body(description: description, diagnostics: diagnostics),
    });
  }
}

/// Opens a report URI in another app. Returns false when no app took it.
typedef BugReportLauncher = Future<bool> Function(Uri uri);

Future<bool> openBugReportUri(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}
