import 'package:exifframe/app_info.dart';
import 'package:exifframe/changelog.dart';
import 'package:exifframe/screens/home_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/changelog_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a fresh install shows no popup and remembers the version', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await ChangelogStore.pending(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ChangelogStore.seenVersionKey), AppInfo.version);
  });

  test('an update from 1.0.5 shows only the 1.0.6 changes once', () async {
    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: '1.0.5',
    });
    final entries = await ChangelogStore.pending();
    expect(entries.map((entry) => entry.version), ['1.0.6']);
    // Seen is stored only when the popup opens.
    expect(await ChangelogStore.pending(), hasLength(1));
    await ChangelogStore.markSeen();
    expect(await ChangelogStore.pending(), isEmpty);
  });

  test('an update from 1.0.4 shows 1.0.6 and 1.0.5, newest first', () async {
    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: '1.0.4',
    });
    final entries = await ChangelogStore.pending();
    expect(entries.map((entry) => entry.version), ['1.0.6', '1.0.5']);
    await ChangelogStore.markSeen();
    expect(await ChangelogStore.pending(), isEmpty);
  });

  test(
    'an update from 1.0.2 shows every newer release, newest first',
    () async {
      SharedPreferences.setMockInitialValues({
        ChangelogStore.seenVersionKey: '1.0.2',
      });
      final entries = await ChangelogStore.pending();
      expect(entries.map((entry) => entry.version), [
        '1.0.6',
        '1.0.5',
        '1.0.4',
        '1.0.3',
      ]);
      await ChangelogStore.markSeen();
      expect(await ChangelogStore.pending(), isEmpty);
    },
  );

  test(
    'an existing install with no marker gets every skipped release',
    () async {
      SharedPreferences.setMockInitialValues({'guide_seen': true});
      final entries = await ChangelogStore.pending();
      expect(entries.map((entry) => entry.version), [
        '1.0.6',
        '1.0.5',
        '1.0.4',
        '1.0.3',
        '1.0.2',
      ]);
      await ChangelogStore.markSeen();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ChangelogStore.seenVersionKey), AppInfo.version);
    },
  );

  test('a same-version rebuild shows the current changes once', () async {
    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: '1.0.4+54',
    });
    final entries = await ChangelogStore.pending(
      currentVersion: '1.0.4',
      currentRelease: 55,
    );
    expect(entries.map((entry) => entry.version), ['1.0.4']);
    await ChangelogStore.markSeen(currentVersion: '1.0.4', currentRelease: 55);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ChangelogStore.seenVersionKey), '1.0.4+55');
    expect(
      await ChangelogStore.pending(currentVersion: '1.0.4', currentRelease: 55),
      isEmpty,
    );
  });

  test('the same version or an older one shows no popup', () async {
    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: AppInfo.version,
    });
    expect(await ChangelogStore.pending(), isEmpty);

    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: '9.9.9',
    });
    expect(await ChangelogStore.pending(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ChangelogStore.seenVersionKey), AppInfo.version);
  });

  testWidgets('the changelog card shows groups and closes', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final entries = ChangelogStore.entriesForUpdate('1.0.2', '1.0.4');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open-changelog'),
                onPressed: () => showChangelogDialog(context, entries),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-changelog')));
    await tester.pumpAndSettle();
    expect(find.text('What\'s new'), findsOneWidget);
    expect(find.text('Versions 1.0.3 to 1.0.4'), findsOneWidget);
    expect(find.text('Handwritten joins the frame'), findsOneWidget);
    expect(find.textContaining('Notifications switch'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('GOT IT'));
    await tester.pumpAndSettle();
    expect(find.text('What\'s new'), findsNothing);
  });

  testWidgets('the home page shows What\'s new after an update', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      ChangelogStore.seenVersionKey: '1.0.3',
      'guide_seen': true,
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: const HomeScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('What\'s new'), findsOneWidget);
    expect(find.text('Versions 1.0.4 to 1.0.6'), findsOneWidget);
    await tester.tap(find.text('GOT IT'));
    await tester.pumpAndSettle();
    expect(find.text('What\'s new'), findsNothing);
    expect(await ChangelogStore.pending(), isEmpty);
  });

  testWidgets('the home page stays clean on a fresh install', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: const HomeScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(find.text('What\'s new'), findsNothing);
  });
}
