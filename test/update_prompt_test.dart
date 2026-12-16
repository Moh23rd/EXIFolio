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
    return File('${Directory.systemTemp.path}/EXIFolio-test.apk');
  }

  @override
  Future<void> install(File apk) async {
    installs++;
  }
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

  testWidgets('the popup fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final updater = _FakeUpdater();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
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

    expect(tester.takeException(), isNull);
    expect(find.text('Update ready'), findsOneWidget);
    expect(find.textContaining('Play Protect may warn'), findsOneWidget);
    expect(find.text('UPDATE').hitTestable(), findsOneWidget);
    expect(find.text('LATER').hitTestable(), findsOneWidget);

    await tester.tap(find.text('LATER'));
    await tester.pumpAndSettle();
    expect(find.text('Update ready'), findsNothing);
  });
}
