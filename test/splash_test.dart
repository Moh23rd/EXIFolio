import 'package:exifframe/screens/splash_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/wordmark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the splash draws the two wordmark rules and no underline', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: SplashScreen(onReveal: () {}, onDone: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    // Let the splash's hold timer finish, so the test leaves no timer behind.
    await tester.pump(const Duration(milliseconds: 3000));

    final wordmark = find.byType(Wordmark);
    expect(wordmark, findsOneWidget);

    final textFinder = find.descendant(
      of: wordmark,
      matching: find.byType(Text),
    );
    expect(textFinder, findsOneWidget);
    final text = tester.widget<Text>(textFinder);
    expect(text.style?.decoration, TextDecoration.none);

    // Without a Material surface, Flutter gives text a debug double underline.
    // That was the extra yellow line under the splash wordmark.
    final defaultStyle = DefaultTextStyle.of(textFinder.evaluate().single)
        .style;
    expect(defaultStyle.decoration, isNot(TextDecoration.underline));

    final rules = find.descendant(
      of: wordmark,
      matching: find.byType(DecoratedBox),
    );
    expect(rules, findsNWidgets(2));
  });
}
