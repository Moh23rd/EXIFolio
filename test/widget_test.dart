import 'package:exifframe/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen offers the photo picker', (tester) async {
    await tester.pumpWidget(const ExifFrameApp());

    expect(find.text('ExifFrame'), findsOneWidget);
    expect(find.text('CHOOSE A PHOTO'), findsOneWidget);
  });
}
