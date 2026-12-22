import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/metadata_edit_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TextEditingController _controller(WidgetTester tester, String key) {
  final field = tester.widget<TextField>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)),
  );
  return field.controller!;
}

Future<void> _pumpDetails(
  WidgetTester tester,
  PhotoExif exif, {
  Size physicalSize = const Size(1080, 2400),
  double devicePixelRatio = 3,
}) async {
  tester.view.physicalSize = physicalSize;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: MetadataEditScreen(exif: exif, original: exif),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('a non-finite coordinate is not GPS', () {
    const exif = PhotoExif(latitude: double.nan, longitude: 139.7671);
    expect(exif.hasGps, isFalse);
    expect(exif.coordinatesLabel, isNull);
  });

  test('clearing every field leaves no displayed metadata', () {
    expect(
      const PhotoExif(model: 'Pixel 10', tagCount: 12).hasDisplayedMetadata,
      isTrue,
    );
    expect(const PhotoExif(tagCount: 12).hasDisplayedMetadata, isFalse);
  });

  testWidgets('missing GPS leaves the coordinate fields blank', (tester) async {
    const exif = PhotoExif(
      model: 'Pixel 10',
      latitude: double.nan,
      longitude: double.nan,
    );
    await _pumpDetails(tester, exif);

    expect(_controller(tester, 'details-latitude').text, isEmpty);
    expect(_controller(tester, 'details-longitude').text, isEmpty);
    expect(find.text('NaN'), findsNothing);
  });

  testWidgets('a real GPS pair shows four decimal places', (tester) async {
    const exif = PhotoExif(latitude: 35.681236, longitude: 139.767125);
    await _pumpDetails(tester, exif);

    expect(_controller(tester, 'details-latitude').text, '35.6812');
    expect(_controller(tester, 'details-longitude').text, '139.7671');
  });

  testWidgets('a field keeps focus when the keyboard opens the scroll fade', (
    tester,
  ) async {
    // A tall phone fits the whole form at rest, so the keyboard turns the
    // scroll fade on for the first time while a field is focused.
    await _pumpDetails(
      tester,
      const PhotoExif(model: 'Pixel 10'),
      physicalSize: const Size(1280, 2856),
      devicePixelRatio: 2.625,
    );
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.maxScrollExtent, 0, reason: 'the page fits at rest');
    final camera = find.byType(TextField).first;
    await tester.tap(camera);
    await tester.pump();
    final focus = FocusManager.instance.primaryFocus;
    expect(focus, isNotNull);
    expect(tester.testTextInput.isVisible, isTrue);

    // The keyboard shrinks the page and starts the top and bottom fades.
    tester.view.viewInsets = const FakeViewPadding(bottom: 1000);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(FocusManager.instance.primaryFocus, same(focus));
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(camera, 'Pixel 10 Pro');
    await tester.pump();
    expect(tester.widget<TextField>(camera).controller!.text, 'Pixel 10 Pro');
  });
}
