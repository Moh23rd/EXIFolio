import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/scroll_fade.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _frame = Key('scroll-fade-frame');

/// The dark shell is black, the list is one solid colour, so the paper band
/// and the content are easy to tell apart in the captured pixels.
const _paper = [0, 0, 0];
const _content = [0xE4, 0x57, 0x2E];

int _distance(List<int> a, List<int> b) =>
    (a[0] - b[0]).abs() + (a[1] - b[1]).abs() + (a[2] - b[2]).abs();

class _Screen {
  const _Screen(this.width, this.pixels);

  final int width;
  final Uint8List pixels;

  List<int> at(int x, int y) {
    final index = (y * width + x) * 4;
    return [pixels[index], pixels[index + 1], pixels[index + 2]];
  }
}

Future<_Screen> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_frame),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  });
  expect(bytes, isNotNull, reason: 'the fade area did not render to pixels');
  return _Screen(boundary.size.width.round(), bytes!);
}

/// Reads one column down the top of the fade area. The first row must be full
/// paper, the band must pass through several in-between rows, and no row pair
/// may jump from one colour to the other. A one pixel line fails both the
/// count and the step.
void _expectSmoothBand(_Screen screen, String label, {required int minRows}) {
  // A line at the edge would run across the width, so the whole top edge is
  // checked, not only one column. Both corners must be clean too.
  for (final x in [8, screen.width ~/ 2, screen.width - 9]) {
    // The gradient resolves at the centre of each pixel, so the first row of a
    // short band is near paper, not exactly paper. A cut edge would be far off.
    final top = screen.at(x, 0);
    expect(
      _distance(top, _paper),
      lessThanOrEqualTo(30),
      reason: '$label at x=$x: the top row is not near paper ($top)',
    );

    var fading = 0;
    var maxStep = 0;
    var previous = top;
    for (var y = 1; y <= 30; y++) {
      final color = screen.at(x, y);
      final step = _distance(color, previous);
      if (step > maxStep) maxStep = step;
      final offPaper = _distance(color, _paper);
      final offContent = _distance(color, _content);
      if (offPaper > 6 && offContent > 6) fading++;
      previous = color;
    }

    final bottom = screen.at(x, 30);
    expect(
      _distance(bottom, _content),
      lessThanOrEqualTo(6),
      reason: '$label at x=$x: the band does not end in the content ($bottom)',
    );
    expect(
      fading,
      greaterThanOrEqualTo(minRows),
      reason: '$label at x=$x: only $fading rows fade; the band is a line',
    );
    expect(
      maxStep,
      lessThan(80),
      reason: '$label at x=$x: a hard edge jumps $maxStep in one row',
    );
  }
}

void main() {
  testWidgets('the top band fades over several rows with no hard line', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: _frame,
              child: SizedBox(
                width: 300,
                height: 400,
                child: ScrollFade(
                  extent: 22,
                  child: ListView.builder(
                    controller: controller,
                    itemCount: 40,
                    itemBuilder: (context, index) => const SizedBox(
                      height: 100,
                      child: ColoredBox(color: Color(0xFFE4572E)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // A two pixel scroll still opens the full minimum band. The old code drew
    // a one pixel line here, so this is the state that must stay smooth.
    controller.jumpTo(2);
    await tester.pump();
    await tester.pump();
    _expectSmoothBand(await _capture(tester), 'small scroll', minRows: 4);

    // A real drag moves the content under the full 22 pixel band.
    await tester.drag(find.byType(ListView), const Offset(0, -80));
    await tester.pumpAndSettle();
    _expectSmoothBand(await _capture(tester), 'after a drag', minRows: 8);
  });

  testWidgets('a list that fits keeps its pixels under the idle mask', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: _frame,
              child: SizedBox(
                width: 300,
                height: 400,
                child: ScrollFade(
                  child: ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      SizedBox(
                        height: 400,
                        child: ColoredBox(color: Color(0xFFE4572E)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final screen = await _capture(tester);
    for (final (x, y) in [(1, 1), (150, 200), (298, 398)]) {
      expect(
        _distance(screen.at(x, y), _content),
        lessThanOrEqualTo(2),
        reason: 'the idle mask changed pixel $x,$y',
      );
    }
  });
}
