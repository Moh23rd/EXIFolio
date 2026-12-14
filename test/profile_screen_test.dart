import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the pull on the maker pill opens the maker page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final settings = SettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      SettingsScope(
        controller: settings,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pill = find.byKey(const ValueKey('maker-pill'));
    expect(pill, findsOneWidget);

    // A pull past the last notch, then the page rises. The page keeps moving,
    // so the test pumps fixed frames instead of waiting for a still screen.
    await tester.drag(pill, const Offset(0, -150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(tester.takeException(), isNull);
    expect(find.text('Moh23rd'), findsWidgets);
    expect(find.text('SELECTED WORK'), findsOneWidget);
    expect(find.text('Sixfold'), findsOneWidget);
    expect(find.text('Melo'), findsOneWidget);
    expect(find.text('EXIFolio'), findsWidgets);
    expect(find.text('MOHRD9685@GMAIL.COM'), findsOneWidget);

    // The country must not creep back, and the photo page must be listed.
    final copy = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
        .join(' ')
        .toLowerCase();
    expect(copy, isNot(contains('canada')));
    expect(find.text('Pexels'), findsOneWidget);
  });
}
