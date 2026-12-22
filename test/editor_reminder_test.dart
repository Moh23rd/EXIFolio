import 'dart:async';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_look.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/editor_session_store.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/services/unsaved_work_reminder.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReminder extends UnsavedWorkReminder {
  bool scheduleResult = true;
  int scheduleCalls = 0;
  int cancelCalls = 0;
  Duration? lastDelay;

  @override
  Future<bool> schedule({
    Duration delay = UnsavedWorkReminder.reminderDelay,
  }) async {
    scheduleCalls++;
    lastDelay = delay;
    return scheduleResult;
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }
}

class _PendingReminder extends _FakeReminder {
  final List<Completer<bool>> _pending = [];

  @override
  Future<bool> schedule({Duration delay = UnsavedWorkReminder.reminderDelay}) {
    scheduleCalls++;
    lastDelay = delay;
    final result = Completer<bool>();
    _pending.add(result);
    return result.future;
  }

  void finish(int index) => _pending[index].complete(true);
}

class _FakeStore extends EditorSessionStore {
  EditorSession? saved;

  @override
  Future<void> save(EditorSession session) async {
    saved = session;
  }

  @override
  Future<void> clearRecord() async {
    saved = null;
  }

  @override
  Future<void> clear() async {
    saved = null;
  }
}

class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  final picture = recorder.endRecording();
  return picture.toImage(400, 300);
}

Future<void> _lifecycle(WidgetTester tester, String state) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/lifecycle',
    const StringCodec().encodeMessage(state),
    (_) {},
  );
  await tester.pump();
  await tester.pump();
}

Future<SettingsController> _enabledSettings() async {
  SharedPreferences.setMockInitialValues({'notifications_enabled': true});
  final settings = SettingsController();
  await settings.load();
  return settings;
}

Future<void> _pumpEditor(
  WidgetTester tester, {
  required SettingsController settings,
  required _FakeReminder reminder,
  _FakeStore? store,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final image = await tester.runAsync(_photo);
  const exif = PhotoExif(tagCount: 0);
  final session = PhotoSession(
    path: 'test.jpg',
    preview: image!,
    exif: exif,
    caption: FrameCaption.fromExif(exif),
    format: ImageFormat.jpeg,
  );
  await tester.pumpWidget(
    SettingsScope(
      controller: settings,
      child: MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(
          photoPath: 'test.jpg',
          loader: _Preloaded(session),
          reminder: reminder,
          sessionStore: store ?? _FakeStore(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _makeUnsavedWork(WidgetTester tester) async {
  await tester.tap(find.text('Content'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Text box'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Waiting for a caption');
  await tester.tap(find.text('SAVE'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'leaving a changed frame schedules one reminder, returning cancels it',
    (tester) async {
      final settings = await _enabledSettings();
      addTearDown(settings.dispose);
      final reminder = _FakeReminder();
      await _pumpEditor(tester, settings: settings, reminder: reminder);
      await _makeUnsavedWork(tester);

      await _lifecycle(tester, 'AppLifecycleState.paused');
      expect(reminder.scheduleCalls, 1);
      expect(reminder.lastDelay, UnsavedWorkReminder.reminderDelay);

      await _lifecycle(tester, 'AppLifecycleState.resumed');
      expect(reminder.cancelCalls, greaterThanOrEqualTo(1));
    },
  );

  testWidgets('undoing back to the first frame removes the unsaved work', (
    tester,
  ) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);
    await tester.tap(find.byKey(const Key('editor-undo')));
    await tester.pumpAndSettle();

    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 0);
    await _lifecycle(tester, 'AppLifecycleState.resumed');
  });

  testWidgets('a template change counts as unsaved work', (tester) async {
    final semantics = tester.ensureSemantics();
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);

    await tester.tap(find.bySemanticsLabel(RegExp('^Gallery template')));
    await tester.pumpAndSettle();
    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 1);
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    semantics.dispose();
  });

  testWidgets('a clean frame schedules nothing', (tester) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 0);
  });

  testWidgets('notifications off schedules nothing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsController();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 0);
  });

  testWidgets('closing the editor clears any reminder', (tester) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);
    expect(reminder.cancelCalls, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(reminder.cancelCalls, 1);
  });

  testWidgets('a paused frame with unsaved work saves the editor session', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    final store = _FakeStore();
    await _pumpEditor(
      tester,
      settings: settings,
      reminder: reminder,
      store: store,
    );
    await tester.tap(find.bySemanticsLabel(RegExp('^Gallery template')));
    await tester.pumpAndSettle();
    await _makeUnsavedWork(tester);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    await tester.pumpAndSettle();
    final saved = store.saved;
    expect(saved, isNotNull);
    expect(saved!.templateId, 'gallery');
    expect(saved.textBox, 'Waiting for a caption');
    expect(saved.slots.single?.path, 'test.jpg');
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    semantics.dispose();
  });

  testWidgets('a saved session restores the frame as unsaved work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder();
    final store = _FakeStore();
    final image = await tester.runAsync(_photo);
    const exif = PhotoExif(tagCount: 0);
    final session = PhotoSession(
      path: 'test.jpg',
      preview: image!,
      exif: exif,
      caption: FrameCaption.fromExif(exif),
      format: ImageFormat.jpeg,
    );
    const saved = EditorSession(
      templateId: 'gallery',
      text: FrameText(),
      signature: null,
      textBox: 'Waiting for a caption',
      look: FrameLook.none,
      paper: null,
      aspect: null,
      alignment: null,
      slots: [EditorSessionSlot(path: 'test.jpg')],
    );
    await tester.pumpWidget(
      SettingsScope(
        controller: settings,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: EditorScreen.restore(
            saved,
            loader: _Preloaded(session),
            reminder: reminder,
            sessionStore: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gallery'), findsWidgets);
    expect(reminder.cancelCalls, 1);
    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for a caption'), findsOneWidget);

    // The restored frame is still unsaved, so a pause saves it and reminds.
    await _lifecycle(tester, 'AppLifecycleState.paused');
    await tester.pumpAndSettle();
    expect(store.saved?.textBox, 'Waiting for a caption');
    expect(reminder.scheduleCalls, 1);
  });

  testWidgets('a reminder that finishes after return is cancelled', (
    tester,
  ) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _PendingReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 1);
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    final cancels = reminder.cancelCalls;
    reminder.finish(0);
    await tester.pump();
    await tester.pump();
    expect(reminder.cancelCalls, cancels + 1);
  });

  testWidgets('a late reminder does not cancel a newer pause', (tester) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _PendingReminder();
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    final cancels = reminder.cancelCalls;
    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 2);

    reminder.finish(0);
    await tester.pump();
    await tester.pump();
    expect(reminder.cancelCalls, cancels);

    reminder.finish(1);
    await tester.pump();
    await tester.pump();
    expect(reminder.cancelCalls, cancels);
  });

  testWidgets('a reminder that fails to schedule stays quiet', (tester) async {
    final settings = await _enabledSettings();
    addTearDown(settings.dispose);
    final reminder = _FakeReminder()..scheduleResult = false;
    await _pumpEditor(tester, settings: settings, reminder: reminder);
    await _makeUnsavedWork(tester);

    await _lifecycle(tester, 'AppLifecycleState.paused');
    expect(reminder.scheduleCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
