import 'dart:async';
import 'dart:io';

import 'package:exifframe/services/app_updater.dart';
import 'package:exifframe/widgets/update_prompt.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _update = AppUpdate(
  version: '0.7.0',
  notes: '',
  apkUrl: 'https://example.com/EXIFolio.apk',
  pageUrl: 'https://example.com',
);

class _FakeUpdater extends AppUpdater {
  _FakeUpdater();

  bool allowed = false;
  bool openedSettings = false;
  int downloads = 0;
  int installs = 0;
  Completer<File>? gate;

  @override
  Future<bool> canInstall() async => allowed;

  @override
  Future<void> allowInstalls() async {
    openedSettings = true;
  }

  @override
  Future<File> download(
    AppUpdate update, {
    void Function(int received, int total)? onProgress,
  }) async {
    downloads++;
    if (gate != null) return gate!.future;
    return File('${Directory.systemTemp.path}/EXIFolio-test.apk');
  }

  @override
  Future<void> install(File apk) async {
    installs++;
  }
}

Future<void> _pumpPrompt(
  WidgetTester tester, {
  required Size size,
  required AppUpdater updater,
  required double textScale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(
              showUpdatePrompt(context, _update, updater: updater),
            ),
            child: const Text('CHECK'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('CHECK'));
  await tester.pumpAndSettle();
}

void _expectOnScreen(WidgetTester tester, Finder finder, Size screen) {
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0), reason: '$finder left');
  expect(rect.top, greaterThanOrEqualTo(0), reason: '$finder top');
  expect(rect.right, lessThanOrEqualTo(screen.width), reason: '$finder right');
  expect(
    rect.bottom,
    lessThanOrEqualTo(screen.height),
    reason: '$finder bottom',
  );
}

Future<void> _lifecycle(WidgetTester tester, String state) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/lifecycle',
    const StringCodec().encodeMessage(state),
    (_) {},
  );
  await tester.pump();
}

void main() {
  testWidgets('the popup continues by itself after installs are allowed', (
    tester,
  ) async {
    final updater = _FakeUpdater();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                showUpdatePrompt(context, _update, updater: updater),
              ),
              child: const Text('CHECK'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('CHECK'));
    await tester.pumpAndSettle();
    expect(find.text('Update ready'), findsOneWidget);
    expect(find.textContaining('0.7.0'), findsOneWidget);
    expect(find.textContaining('Play Protect may warn'), findsOneWidget);
    expect(find.textContaining('tap Keep app'), findsOneWidget);

    await tester.tap(find.text('UPDATE'));
    await tester.pumpAndSettle();
    expect(find.text('Allow installs'), findsOneWidget);
    expect(updater.downloads, 0);

    await tester.tap(find.text('OPEN SETTINGS'));
    await tester.pump();
    expect(updater.openedSettings, isTrue);
    expect(updater.downloads, 0);

    // The user turns the switch on in the phone settings and comes back. The
    // app must not wait for a second tap.
    updater.allowed = true;
    await _lifecycle(tester, 'AppLifecycleState.inactive');
    await _lifecycle(tester, 'AppLifecycleState.paused');
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    // A second resume must not run the check twice or pop twice.
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(updater.downloads, 1);
    expect(updater.installs, 1);
    expect(find.text('Allow installs'), findsNothing);
    expect(find.textContaining('Follow the Android prompt'), findsOneWidget);
  });

  testWidgets('the popup waits when the switch is still off', (tester) async {
    final updater = _FakeUpdater();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                showUpdatePrompt(context, _update, updater: updater),
              ),
              child: const Text('CHECK'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('CHECK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPDATE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN SETTINGS'));
    await tester.pump();

    await _lifecycle(tester, 'AppLifecycleState.paused');
    await _lifecycle(tester, 'AppLifecycleState.resumed');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Allow installs'), findsOneWidget);
    expect(
      find.text(
        'The switch is still off. Turn on "Allow from this '
        'source", then come back.',
      ),
      findsOneWidget,
    );
    expect(updater.downloads, 0);
  });

  for (final (name, size) in <(String, Size)>[
    ('portrait', const Size(320, 480)),
    ('landscape', const Size(480, 320)),
  ]) {
    testWidgets('the update prompt fits 320dp at 200% font in $name', (
      tester,
    ) async {
      await _pumpPrompt(
        tester,
        size: size,
        updater: _FakeUpdater(),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Update ready'), findsOneWidget);
      _expectOnScreen(tester, find.text('Update ready'), size);
      for (final label in ['LATER', 'UPDATE']) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
        _expectOnScreen(tester, find.text(label), size);
      }

      // The Play Protect note sits in the scrollable body and must be reachable.
      final note = find.textContaining('Play Protect may warn');
      expect(note, findsOneWidget);
      final scrollable = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Scrollable),
      );
      expect(scrollable, findsOneWidget);
      await tester.scrollUntilVisible(note, 80, scrollable: scrollable);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final viewport = tester.getRect(scrollable);
      final noteRect = tester.getRect(note);
      expect(noteRect.overlaps(viewport), isTrue);
      expect(noteRect.left, greaterThanOrEqualTo(0));
      expect(noteRect.right, lessThanOrEqualTo(size.width));

      // The title and both actions stay on screen while the body scrolls.
      expect(find.text('Update ready').hitTestable(), findsOneWidget);
      for (final label in ['LATER', 'UPDATE']) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
        _expectOnScreen(tester, find.text(label), size);
      }

      await tester.tap(find.text('LATER'));
      await tester.pumpAndSettle();
      expect(find.text('Update ready'), findsNothing);
    });

    testWidgets('the install prompt fits 320dp at 200% font in $name', (
      tester,
    ) async {
      await _pumpPrompt(
        tester,
        size: size,
        updater: _FakeUpdater(),
        textScale: 2,
      );

      await tester.tap(find.text('UPDATE'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Allow installs'), findsOneWidget);
      _expectOnScreen(tester, find.text('Allow installs'), size);
      for (final label in ['NOT NOW', 'OPEN SETTINGS']) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
        _expectOnScreen(tester, find.text(label), size);
      }

      await tester.tap(find.text('OPEN SETTINGS'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Waiting for the switch'), findsOneWidget);
      final again = find.text('OPEN SETTINGS AGAIN');
      expect(again.hitTestable(), findsOneWidget);
      _expectOnScreen(tester, again, size);

      await _lifecycle(tester, 'AppLifecycleState.paused');
      await _lifecycle(tester, 'AppLifecycleState.resumed');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('The switch is still off'), findsOneWidget);
      expect(again.hitTestable(), findsOneWidget);
      _expectOnScreen(tester, again, size);
      expect(find.text('NOT NOW').hitTestable(), findsOneWidget);

      await tester.tap(find.text('NOT NOW'));
      await tester.pumpAndSettle();
      expect(find.text('Allow installs'), findsNothing);
    });

    testWidgets('the download prompt fits 320dp at 200% font in $name', (
      tester,
    ) async {
      final gate = Completer<File>();
      final updater = _FakeUpdater()
        ..allowed = true
        ..gate = gate;
      await _pumpPrompt(tester, size: size, updater: updater, textScale: 2);

      await tester.tap(find.text('UPDATE'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Getting the update'), findsOneWidget);
      _expectOnScreen(tester, find.text('Getting the update'), size);
      expect(find.textContaining('Starting the download'), findsOneWidget);
      _expectOnScreen(tester, find.byType(LinearProgressIndicator), size);

      gate.completeError(StateError('offline'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Getting the update'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
