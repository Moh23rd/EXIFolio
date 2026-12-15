import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the Appearance label keeps one line on a 320 px screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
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

    final label = find.text('Appearance');
    expect(label, findsOneWidget);
    // One line of the 20 px title style is under 30 px tall. Two lines are
    // more than 40 px, so the height shows the label did not wrap. Before the
    // fix the row gave the label a narrow width and it wrapped.
    expect(tester.getSize(label).height, lessThan(30));
    expect(find.byKey(const Key('notifications-switch')), findsOneWidget);
    expect(find.byKey(const Key('notifications-help')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
