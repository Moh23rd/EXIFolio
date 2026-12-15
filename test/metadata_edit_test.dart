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

Future<void> _pumpDetails(WidgetTester tester, PhotoExif exif) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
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
}
