import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
import '../frames/frame_palette.dart';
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
    this.extraPhotos = const [],
    this.blurPhoto,
    this.aspect,
    this.alignment,
    this.paper,
    this.palette,
    this.look = FrameLook.none,
  });

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four. A null is an
  /// empty box.
  final List<ui.Image?> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final double? aspect;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final FramePalette? palette;
  final FrameLook look;

  @override
  State<AspectRatioScreen> createState() => _AspectRatioScreenState();
}

/// One shape: the ratio, a word for it, and the shape drawn to scale.
class _Shape {
  const _Shape(this.label, this.aspect, this.note);

  final String label;
  final double? aspect;
  final String note;
}

const _shapes = <_Shape>[
  _Shape('Auto', null, 'The template shape'),
  _Shape('1:1', 1, 'Square'),
  _Shape('4:5', 0.8, 'Portrait'),
  _Shape('3:2', 1.5, 'Landscape'),
  _Shape('9:16', 0.5625, 'Story'),
];

class _AspectRatioScreenState extends State<AspectRatioScreen> {
  double? _aspect;

  @override
  void initState() {
    super.initState();
    _aspect = widget.aspect;
  }

  double get _previewAspect {
    final aspect = _aspect;
    if (aspect != null) return aspect;
    return FrameComposition.aspectFor(
      template: widget.template,
      caption: widget.caption,
      photo: widget.photo,
      extraPhotos: widget.extraPhotos,
      alignment: widget.alignment,
      paper: widget.paper,
      palette: widget.palette,
      look: widget.look,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              eyebrow: 'Format',
              title: 'Shape',
              trailing: PrimaryButton(
                label: 'Done',
                onPressed: () =>
                    Navigator.of(context).pop(AspectRatioResult(_aspect)),
                compact: true,
              ),
            ),
            Expanded(
              child: EditorWorkbench(
                previewKey: const Key('aspect-preview'),
                previewAspect: _previewAspect,
                preview: AnimatedFramePreview(
                  photo: widget.photo,
                  extraPhotos: widget.extraPhotos,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: widget.paper,
                  palette: widget.palette,
                  aspect: _aspect,
                  look: widget.look,
                ),
                fullPreview: FullFrameScreen(
                  photo: widget.photo,
                  extraPhotos: widget.extraPhotos,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: widget.paper,
                  palette: widget.palette,
                  aspect: _aspect,
                  look: widget.look,
                ),
                controls: PageScroll(
                  key: const Key('aspect-controls'),
                  maxWidth: 620,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    for (final shape in _shapes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _ShapeRow(
                          shape: shape,
                          selected: _aspect == shape.aspect,
                          onTap: () => setState(() => _aspect = shape.aspect),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'The frame grows around the photo, so no part of it is '
                      'lost. The extra space takes the paper colour or the '
                      'blur.',
                      style: AppText.note.copyWith(color: palette.inkSoft),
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

/// One full-width shape choice: a small drawing of the ratio, its name and a
/// note. The whole row is the button.
class _ShapeRow extends StatelessWidget {
  const _ShapeRow({
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final _Shape shape;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final foreground = selected ? palette.paper : palette.ink;
    final secondary = selected
        ? palette.paper.withValues(alpha: 0.72)
        : palette.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: '${shape.label} shape',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            height: 54,
            padding: const EdgeInsets.fromLTRB(16, 0, 14, 0),
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: corners.shape(corners.tile),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Center(
                    child: _ShapeGlyph(aspect: shape.aspect, color: foreground),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 46,
                  child: Text(
                    shape.label,
                    maxLines: 1,
                    style: AppText.weight(
                      AppText.value,
                      500,
                    ).copyWith(color: foreground, fontSize: 13.5),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    shape.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.note.copyWith(
                      color: secondary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, size: 18, color: palette.paper),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A rectangle drawn at the chosen ratio inside a 20-unit square. Auto keeps
/// the template shape, so it gets the shape icon instead.
class _ShapeGlyph extends StatelessWidget {
  const _ShapeGlyph({required this.aspect, required this.color});

  final double? aspect;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = aspect;
    if (ratio == null) {
      return Icon(Icons.aspect_ratio_rounded, size: 17, color: color);
    }
    const box = 20.0;
    final wide = ratio >= 1;
    final width = wide ? box : box * ratio;
    final height = wide ? box / ratio : box;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color, width: 1.5),
      ),
    );
  }
}
