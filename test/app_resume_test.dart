import 'package:exifframe/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a snackbar leaves when the app comes back from the background', (
    tester,
  ) async {
    await tester.pumpWidget(const ExifolioApp());
    await tester.pump(const Duration(milliseconds: 3700));
    await tester.pumpAndSettle();

    // A long duration proves the app clears the snackbar; the timer cannot
    // have reached its end during the test.
    final messenger = tester.state<ScaffoldMessengerState>(
      find.byType(ScaffoldMessenger),
    );
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Saved to Photos'),
        duration: Duration(minutes: 5),
      ),
    );
    await tester.pump();
    expect(find.text('Saved to Photos'), findsOneWidget);

    // The phone goes to another app and comes back.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Saved to Photos'), findsNothing);
  });
}
