import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/services/unsaved_work_reminder.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReminder extends UnsavedWorkReminder {
  _FakeReminder({this.allowed = true});

  bool allowed;
  int requestCalls = 0;
  int cancelCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async {
    requestCalls++;
    return allowed;
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
  }
}

Future<void> _pumpSettings(
  WidgetTester tester, {
  required SettingsController settings,
  required _FakeReminder reminder,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    SettingsScope(
      controller: settings,
      child: MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: SettingsScreen(reminder: reminder),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'the Notifications switch asks for permission and saves the choice',
    (tester) async {
      final settings = SettingsController();
      addTearDown(settings.dispose);
      final reminder = _FakeReminder();
      await _pumpSettings(tester, settings: settings, reminder: reminder);

      expect(find.text('Notifications'), findsOneWidget);
      final toggle = find.byKey(const Key('notifications-switch'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(reminder.requestCalls, 1);
      expect(settings.notificationsEnabled, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('notifications_enabled'), isTrue);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(settings.notificationsEnabled, isFalse);
      expect(reminder.cancelCalls, 1);
      expect(prefs.getBool('notifications_enabled'), isFalse);
    },
  );

  testWidgets(
    'a denied permission keeps the switch off and offers phone settings',
    (tester) async {
      final settings = SettingsController();
      addTearDown(settings.dispose);
      final reminder = _FakeReminder(allowed: false);
      await _pumpSettings(tester, settings: settings, reminder: reminder);

      await tester.tap(find.byKey(const Key('notifications-switch')));
      await tester.pumpAndSettle();

      expect(settings.notificationsEnabled, isFalse);
      expect(
        find.text(
          'Allow notifications in your phone settings to get reminders.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('SETTINGS'));
      await tester.pump();
      expect(reminder.openSettingsCalls, 1);
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('the question mark explains the reminder', (tester) async {
    final settings = SettingsController();
    addTearDown(settings.dispose);
    await _pumpSettings(tester, settings: settings, reminder: _FakeReminder());

    await tester.tap(find.byKey(const Key('notifications-help')));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved work reminders'), findsOneWidget);
    expect(find.textContaining('1 hour'), findsOneWidget);
    expect(find.textContaining('unsaved changes'), findsOneWidget);
    expect(find.textContaining('no other notifications'), findsOneWidget);

    await tester.tap(find.text('GOT IT'));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved work reminders'), findsNothing);
  });

  testWidgets('the Notifications row fits a 320 px screen', (tester) async {
    final settings = SettingsController();
    addTearDown(settings.dispose);
    await _pumpSettings(
      tester,
      settings: settings,
      reminder: _FakeReminder(),
      size: const Size(320, 640),
    );

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byKey(const Key('notifications-help')), findsOneWidget);
    expect(find.byKey(const Key('notifications-switch')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone switch turned off flips the app switch back off', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'notifications_enabled': true});
    final settings = SettingsController();
    addTearDown(settings.dispose);
    await settings.load();
    expect(settings.notificationsEnabled, isTrue);
    final reminder = _FakeReminder(allowed: false);

    await _pumpSettings(tester, settings: settings, reminder: reminder);

    expect(settings.notificationsEnabled, isFalse);
    expect(reminder.cancelCalls, 1);
  });
}
