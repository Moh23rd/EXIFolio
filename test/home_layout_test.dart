import 'package:exifframe/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [
    const Size(784, 357),
    const Size(1280, 800),
    const Size(640, 360),
  ]) {
    testWidgets('the home page fills ${size.width.round()} x '
        '${size.height.round()}', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ExifFrameApp());
      // The cold-start page waits for a first raster, or a short clock in a
      // test, then runs its second.
      await tester.pump(const Duration(milliseconds: 3700));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // The type keeps the left, the file list and the action take the right.
      final paragraph = tester.getRect(find.textContaining('Choose a photo.'));
      final reads = tester.getRect(find.text('FROM THE FILE'));
      final button = tester.getRect(find.text('CHOOSE A PHOTO'));

      expect(paragraph.right, lessThanOrEqualTo(size.width));
      expect(button.right, lessThanOrEqualTo(size.width));
      expect(find.text('ON DEVICE'), findsOneWidget);

      if (size.width >= 760) {
        expect(reads.left, greaterThan(paragraph.left));
        expect(button.left, greaterThan(size.width / 2));
      }
    });
  }
}
