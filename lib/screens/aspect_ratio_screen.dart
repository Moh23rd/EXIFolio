import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_template.dart';
import '../frames/photo_crop.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/frame_preview.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';

/// Sets the shape of the photo window: drag to move, pinch to zoom, choose a
/// ratio. The frame itself never leaves the screen.
///
/// Free crop, border and zoom also work straight on the photo in the editor;
/// this screen is for the exact ratio.
class AspectRatioScreen extends StatefulWidget {
  const AspectRatioScreen({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    required this.crop,
    this.alignment,
    this.paper,
  });

  final ui.Image photo;
  final FrameCaption caption;
  final FrameTemplate template;
  final PhotoCrop crop;
  final CaptionAlignment? alignment;
  final Color? paper;

  @override
  State<AspectRatioScreen> createState() => _AspectRatioScreenState();
}

class _AspectRatioScreenState extends State<AspectRatioScreen> {
  static const _ratios = <(String, double?)>[
    ('Original', null),
    ('1:1', 1),
    ('4:5', 0.8),
    ('3:2', 1.5),
    ('9:16', 0.5625),
  ];

  final GlobalKey _previewKey = GlobalKey();

  late PhotoCrop _crop;
  late PhotoCrop _start;
  Offset _pan = Offset.zero;

  @override
  void initState() {
    super.initState();
    _crop = widget.crop;
    _start = widget.crop;
  }

  ui.Size get _imageSize => ui.Size(
    widget.photo.width.toDouble(),
    widget.photo.height.toDouble(),
  );

  void _onScaleStart(ScaleStartDetails details) {
    _start = _crop;
    _pan = Offset.zero;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final box = _previewKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    _pan += details.focalPointDelta;

    final zoom = (_start.zoom * details.scale).clamp(
      PhotoCrop.minZoom,
      PhotoCrop.maxZoom,
    );
    final unit = box.size.width / 1000;
    final contentWidth = FrameComposition.photoWindow(
      widget.template,
      _start,
      _imageSize,
    ).width * unit;
    final contentHeight = contentWidth / _start.aspectOf(_imageSize);
    final slackX = contentWidth * (zoom - 1) / 2;
    final slackY = contentHeight * (zoom - 1) / 2;

    setState(() {
      var offsetX = _start.offsetX;
      var offsetY = _start.offsetY;
      if (slackX > 0) offsetX += _pan.dx / slackX;
      if (slackY > 0) offsetY += _pan.dy / slackY;
      _crop = PhotoCrop(
        aspect: _start.aspect,
        zoom: zoom,
        offsetX: offsetX.clamp(-1.0, 1.0),
        offsetY: offsetY.clamp(-1.0, 1.0),
        inset: _start.inset,
      );
    });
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
                onPressed: () => Navigator.of(context).pop(_crop),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
                  child: GestureDetector(
                    key: _previewKey,
                    onScaleStart: _onScaleStart,
                    onScaleUpdate: _onScaleUpdate,
                    child: FramePreview(
                      photo: widget.photo,
                      caption: widget.caption,
                      template: widget.template,
                      crop: _crop,
                      alignment: widget.alignment,
                      paper: widget.paper,
                    ),
                  ),
                ),
              ),
            ),
            Text(
              'DRAG TO MOVE · PINCH TO ZOOM',
              style: AppText.label.copyWith(color: palette.inkSoft),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                itemCount: _ratios.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final (label, aspect) = _ratios[index];
                  final selected = _crop.aspect == aspect;
                  return _RatioChip(
                    label: label,
                    selected: selected,
                    onTap: () =>
                        setState(() => _crop = _crop.withAspect(aspect)),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 22, 6),
              child: Row(
                children: [
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: palette.ink,
                        inactiveTrackColor: palette.hairline,
                        thumbColor: palette.ink,
                        trackHeight: 2,
                        overlayColor: palette.ink.withValues(alpha: 0.08),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 8,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 16,
                        ),
                      ),
                      child: Slider(
                        min: PhotoCrop.minZoom,
                        max: PhotoCrop.maxZoom,
                        value: _crop.zoom,
                        onChanged: (value) =>
                            setState(() => _crop = _crop.withZoom(value)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextAction(
                    label: 'Reset',
                    onPressed: () =>
                        setState(() => _crop = PhotoCrop.original),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
    return Semantics(
      button: true,
      selected: selected,
      label: '$label shape',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? palette.ink : Colors.transparent,
            border: Border.all(
              color: selected ? palette.ink : palette.hairline,
            ),
            borderRadius: BorderRadius.circular(2),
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
    );
  }
}
