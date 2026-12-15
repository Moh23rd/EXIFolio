import 'package:exifframe/app.dart';
import 'package:exifframe/services/heic_encoder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the footer offers HEIC when the phone can decode it', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(HeicEncoder.channel, (call) async {
      if (call.method == 'hasHeifDecoder') return true;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(HeicEncoder.channel, null),
    );

    await tester.pumpWidget(const ExifolioApp());
    await tester.pump(const Duration(milliseconds: 3700));
    await tester.pumpAndSettle();

    expect(find.text('JPG · PNG · GIF · HEIC · WEBP'), findsOneWidget);
  });
}
