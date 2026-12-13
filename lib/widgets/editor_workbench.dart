import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_route.dart';

/// Keeps the frame in view while the controls scroll.
///
/// The frame has no frame of its own on screen: no panel, no labels and no
/// buttons. It sits on the page and takes all the space the controls do not
/// need, so its caption stays readable in portrait and in landscape.
/// A tap on the frame opens the full preview.
class EditorWorkbench extends StatelessWidget {
  const EditorWorkbench({
    super.key,
    required this.preview,
    required this.controls,
    this.previewKey,
    this.fullPreview,
    this.previewAspect,
  });

  final Widget preview;
  final Widget controls;

  /// Lets a test find the fixed pane and check that it does not move.
  final Key? previewKey;

  /// A full-screen view of the same frame. When it is set, a tap on the frame
  /// opens it.
  final Widget? fullPreview;

  /// The width / height of [preview]. A portrait pane grows to exactly this
  /// shape, so a wide frame leaves no blank band under it.
  final double? previewAspect;

  /// The space above and below the art in portrait.
  static const _portraitTop = 0.0;
  static const _portraitBottom = 8.0;

  /// The side space around the art in portrait.
  static const _portraitSide = 10.0;

  /// The widest the art may grow on a large page.
  static const _maxArt = 820.0;

  @override
  Widget build(BuildContext context) {
    final expand = fullPreview == null
        ? null
        : () => Navigator.of(context).push(appRoute((context) => fullPreview!));
    final frame = RepaintBoundary(child: preview);
    final art = expand == null
        ? frame
        : Semantics(
            button: true,
            label: 'Open full preview',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: expand,
              child: frame,
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;

        if (landscape) {
          final controlsWidth = (constraints.maxWidth * 0.36).clamp(
            292.0,
            430.0,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                key: previewKey,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxArt),
                      child: art,
                    ),
                  ),
                ),
              ),
              SizedBox(width: controlsWidth, child: controls),
            ],
          );
        }

        final artWidth = math.min(
          constraints.maxWidth - _portraitSide * 2,
          _maxArt,
        );
        final ratio = previewAspect;
        final natural = ratio == null || !ratio.isFinite || ratio <= 0
            ? null
            : artWidth / ratio + _portraitTop + _portraitBottom;
        final cap = math.max(240.0, constraints.maxHeight * 0.64);
        final height = (natural ?? constraints.maxHeight * 0.58).clamp(
          240.0,
          cap,
        );

        return Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: height),
              duration: const Duration(milliseconds: 460),
              curve: Curves.easeInOutCubic,
              builder: (context, value, child) =>
                  SizedBox(key: previewKey, height: value, child: child),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  _portraitSide,
                  _portraitTop,
                  _portraitSide,
                  _portraitBottom,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxArt),
                    child: art,
                  ),
                ),
              ),
            ),
            Expanded(child: controls),
          ],
        );
      },
    );
  }
}
