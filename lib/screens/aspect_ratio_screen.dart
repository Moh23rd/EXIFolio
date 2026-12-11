import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_frame_preview.dart';
import '../widgets/editor_workbench.dart';
import '../widgets/full_frame_view.dart';
import '../widgets/page_scroll.dart';
import '../widgets/pressable.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';

/// The chosen frame shape. A null [aspect] keeps the template shape.
class AspectRatioResult {
  const AspectRatioResult(this.aspect);

  final double? aspect;
}

/// Sets the shape of the frame. The whole photo stays visible.
class AspectRatioScreen extends StatefulWidget {
  const AspectRatioScreen({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    this.blurPhoto,
    this.aspect,
    this.alignment,
    this.paper,
  });

  final ui.Image photo;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final double? aspect;
  final CaptionAlignment? alignment;
  final FramePaper? paper;

  @override
  State<AspectRatioScreen> createState() => _AspectRatioScreenState();
}

class _AspectRatioScreenState extends State<AspectRatioScreen> {
  static const _ratios = <(String, double?)>[
    ('Auto', null),
    ('1:1', 1),
    ('4:5', 0.8),
    ('3:2', 1.5),
    ('9:16', 0.5625),
  ];

  double? _aspect;

  String get _shapeLabel {
    for (final (label, aspect) in _ratios) {
      if (aspect == _aspect) return label;
    }
    return 'Custom';
  }

  @override
  void initState() {
    super.initState();
    _aspect = widget.aspect;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              title: 'Aspect ratio',
              trailing: TextAction(
                label: 'Done',
                onPressed: () =>
                    Navigator.of(context).pop(AspectRatioResult(_aspect)),
              ),
            ),
            Expanded(
              child: EditorWorkbench(
                previewKey: const Key('aspect-preview'),
                preview: AnimatedFramePreview(
                  photo: widget.photo,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: widget.paper,
                  aspect: _aspect,
                ),
                fullPreview: FullFrameScreen(
                  photo: widget.photo,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: widget.paper,
                  aspect: _aspect,
                ),
                status: 'Shape · $_shapeLabel',
                controls: PageScroll(
                  key: const Key('aspect-controls'),
                  maxWidth: 560,
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
                  children: [
                    Text(
                      'FRAME SHAPE',
                      style: AppText.label.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, aspect) in _ratios)
                          _RatioChip(
                            label: label,
                            selected: _aspect == aspect,
                            onTap: () => setState(() => _aspect = aspect),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'The whole photo stays visible. The frame grows around it, '
                      'and the extra space uses the paper colour or the blur.',
                      style: AppText.body.copyWith(color: palette.inkSoft),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatioChip extends StatelessWidget {
  const _RatioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label shape',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: ShapeDecoration(
              color: selected ? palette.ink : Colors.transparent,
              shape: corners.shape(
                corners.inside(12),
                BorderSide(
                  color: selected ? palette.ink : palette.hairline,
                ),
              ),
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: AppText.button.copyWith(
                color: selected ? palette.paper : palette.ink,
                fontSize: 11,
              ),
              child: Text(label.toUpperCase()),
            ),
          ),
        ),
      ),
    );
  }
}
