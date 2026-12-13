import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/animated_frame_preview.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  return recorder.endRecording().toImage(400, 300);
}

void main() {
  testWidgets('a new template replaces the frame in place, with no flash', (
    tester,
  ) async {
    final image = await tester.runAsync(_photo);
    addTearDown(image!.dispose);
    var template = paperTemplate;
    late StateSetter setOuter;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 620,
              child: StatefulBuilder(
                builder: (context, setState) {
                  setOuter = setState;
                  return AnimatedFramePreview(
                    photo: image,
                    caption: const FrameCaption(
                      headline: 'Lake Bled',
                      details: 'Nikon D850 · 50 mm · f/1.8',
                    ),
                    template: template,
                    aspect: 1,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FramePreview), findsOneWidget);

    // The old design must not stay under the new one while it fades in: two
    // frames at once are what reads as a flash.
    setOuter(() => template = galleryTemplate);
    await tester.pump();
    expect(find.byType(FramePreview), findsOneWidget);
    expect(
      tester.widget<FramePreview>(find.byType(FramePreview)).template.id,
      galleryTemplate.id,
    );

    await tester.pumpAndSettle();
    expect(find.byType(FramePreview), findsOneWidget);
  });
}
