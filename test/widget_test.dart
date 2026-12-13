import 'package:exifframe/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the splash gives way to the photo picker', (tester) async {
    await tester.pumpWidget(const ExifolioApp());

    // The cold start waits for a raster (or a short clock in a test), then
    // runs its one second animation before the home page.
    expect(find.byType(ExifolioApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3700));
    await tester.pumpAndSettle();

    expect(find.text('EXIFolio'), findsOneWidget);
    expect(find.text('CHOOSE A PHOTO'), findsOneWidget);
  });
}
