import 'package:exifframe/app_info.dart';
import 'package:exifframe/profile/maker_profile.dart';
import 'package:flutter/services.dart';
import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/services/bug_report.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a bug report carries the words and the app facts', () {
    const diagnostics = 'EXIFolio 1.0.6 (14) · Android 17 · Pixel 10';
    final email = BugReport.emailUri(
      description: 'The keyboard closed on Details.',
      diagnostics: diagnostics,
    );
    expect(email.scheme, 'mailto');
    expect(email.path, MakerProfile.email);
    expect(email.queryParameters['subject'], BugReport.subject);
    expect(
      email.queryParameters['body'],
      contains('The keyboard closed on Details.'),
    );
    expect(email.queryParameters['body'], contains(diagnostics));

    final github = BugReport.githubUri(
      description: 'The keyboard closed on Details.',
      diagnostics: diagnostics,
    );
    expect(github.host, 'github.com');
    expect(github.path, '/Moh23rd/EXIFolio/issues/new');
    expect(github.queryParameters['body'], contains(diagnostics));
  });

  testWidgets('Settings opens a bug report and sends it by email', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('app.exifframe/device');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => <String, Object>{
        'release': '17',
        'sdk': 37,
        'manufacturer': 'Google',
        'model': 'Pixel 10',
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    final launched = <Uri>[];
    final settings = SettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      SettingsScope(
        controller: settings,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: SettingsScreen(
            bugReportLauncher: (uri) async {
              launched.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Report a bug'), findsOneWidget);
    final action = find.byKey(const Key('report-bug'));
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bug-report-sheet')), findsOneWidget);
    expect(find.textContaining(AppInfo.versionLabel), findsWidgets);
    expect(find.textContaining('Android 17'), findsWidgets);

    // No empty report leaves the app.
    await tester.tap(find.text('SEND BY EMAIL'));
    await tester.pumpAndSettle();
    expect(launched, isEmpty);

    await tester.enterText(
      find.byKey(const Key('bug-report-field')),
      'The keyboard closed on the Details screen.',
    );
    await tester.pump();
    await tester.tap(find.text('SEND BY EMAIL'));
    await tester.pumpAndSettle();

    expect(launched, hasLength(1));
    expect(launched.single.scheme, 'mailto');
    expect(launched.single.path, MakerProfile.email);
    final body = launched.single.queryParameters['body']!;
    expect(body, contains('The keyboard closed on the Details screen.'));
    expect(body, contains(AppInfo.versionLabel));
    expect(body, contains('Pixel 10'));
    expect(find.byKey(const Key('bug-report-sheet')), findsNothing);
  });

  testWidgets(
    'a GitHub report falls back to the clipboard when no app opens it',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('app.exifframe/device');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => <String, Object>{
          'release': '17',
          'sdk': 37,
          'manufacturer': 'Google',
          'model': 'Pixel 10',
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
            return null;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final launched = <Uri>[];
      final settings = SettingsController();
      addTearDown(settings.dispose);

      await tester.pumpWidget(
        SettingsScope(
          controller: settings,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: SettingsScreen(
              bugReportLauncher: (uri) async {
                launched.add(uri);
                return false;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final action = find.byKey(const Key('report-bug'));
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('bug-report-field')),
        'A border slider is stuck.',
      );
      await tester.pump();
      await tester.tap(find.text('OPEN A GITHUB ISSUE'));
      await tester.pumpAndSettle();

      expect(launched, hasLength(1));
      expect(launched.single.host, 'github.com');
      expect(copied, launched.single.toString());
      expect(
        find.text(
          'No app could open the report. It is copied to the clipboard.',
        ),
        findsOneWidget,
      );
      // The sheet stays open so the user can try the other route.
      expect(find.byKey(const Key('bug-report-sheet')), findsOneWidget);
    },
  );
}
