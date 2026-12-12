import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/editor_workbench.dart';
import '../widgets/frame_preview.dart';
import '../widgets/full_frame_view.dart';
import '../widgets/metadata_table.dart';
import '../widgets/page_scroll.dart';
import '../widgets/pressable.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';

/// The paper the user picked: a colour, the template colour, or a blur.
class FrameColorResult {
  const FrameColorResult(this.paper);

  final FramePaper paper;
}

/// Picks the frame paper: any colour, or a blurred copy of the photo, with a
/// live preview that stays in view.
class FrameColorScreen extends StatefulWidget {
  const FrameColorScreen({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    this.extraPhotos = const [],
    this.blurPhoto,
    this.alignment,
    this.paper,
    this.aspect,
  });

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four.
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final double? aspect;

  @override
  State<FrameColorScreen> createState() => _FrameColorScreenState();
}

class _FrameColorScreenState extends State<FrameColorScreen> {
  late HSLColor _hsl;
  late bool _blur;

  Color get _color => _hsl.toColor();

  FramePaper get _paper =>
      _blur ? const FramePaper.blur() : FramePaper.color(_color);

  double get _previewAspect =>
      widget.aspect ??
      FrameComposition.aspectFor(
        template: widget.template,
        caption: widget.caption,
        photo: widget.photo,
        extraPhotos: widget.extraPhotos,
        alignment: widget.alignment,
        paper: _paper,
      );

  @override
  void initState() {
    super.initState();
    final initial = widget.paper ?? widget.template.defaultPaper;
    _hsl = HSLColor.fromColor(initial?.color ?? widget.template.paper);
    _blur = initial?.blur ?? false;
  }

  void _setColor(Color color) {
    setState(() {
      _hsl = HSLColor.fromColor(color);
      _blur = false;
    });
  }

  void _done() => Navigator.of(context).pop(FrameColorResult(_paper));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              eyebrow: 'Colour',
              title: 'Paper',
              trailing: PrimaryButton(
                label: 'Done',
                onPressed: _done,
                compact: true,
              ),
            ),
            Expanded(
              child: EditorWorkbench(
                previewKey: const Key('colour-preview'),
                previewAspect: _previewAspect,
                preview: FramePreview(
                  photo: widget.photo,
                  extraPhotos: widget.extraPhotos,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: _paper,
                  aspect: widget.aspect,
                ),
                fullPreview: FullFrameScreen(
                  photo: widget.photo,
                  extraPhotos: widget.extraPhotos,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: _paper,
                  aspect: widget.aspect,
                ),
                controls: PageScroll(
                  key: const Key('colour-controls'),
                  maxWidth: 620,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ModeOption(
                            icon: Icons.palette_outlined,
                            label: 'Colour',
                            selected: !_blur,
                            onTap: () => setState(() => _blur = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModeOption(
                            icon: Icons.blur_on,
                            label: 'Blur',
                            selected: _blur,
                            onTap: () => setState(() => _blur = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_blur)
                      const _BlurNote()
                    else ...[
                      _ToneSlider(
                        label: 'Hue',
                        value: '${_hsl.hue.round()}°',
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFF0000),
                            Color(0xFFFFFF00),
                            Color(0xFF00FF00),
                            Color(0xFF00FFFF),
                            Color(0xFF0000FF),
                            Color(0xFFFF00FF),
                            Color(0xFFFF0000),
                          ],
                        ),
                        valuePosition: _hsl.hue,
                        max: 360,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withHue(value)),
                      ),
                      const SizedBox(height: 8),
                      _ToneSlider(
                        label: 'Saturation',
                        value: '${(_hsl.saturation * 100).round()}%',
                        gradient: LinearGradient(
                          colors: [
                            HSLColor.fromAHSL(
                              1,
                              _hsl.hue,
                              0,
                              _hsl.lightness,
                            ).toColor(),
                            HSLColor.fromAHSL(
                              1,
                              _hsl.hue,
                              1,
                              _hsl.lightness,
                            ).toColor(),
                          ],
                        ),
                        valuePosition: _hsl.saturation,
                        max: 1,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withSaturation(value)),
                      ),
                      const SizedBox(height: 8),
                      _ToneSlider(
                        label: 'Lightness',
                        value: '${(_hsl.lightness * 100).round()}%',
                        gradient: LinearGradient(
                          colors: [
                            Colors.black,
                            HSLColor.fromAHSL(
                              1,
                              _hsl.hue,
                              _hsl.saturation,
                              0.5,
                            ).toColor(),
                            Colors.white,
                          ],
                        ),
                        valuePosition: _hsl.lightness,
                        min: 0.05,
                        max: 0.95,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withLightness(value)),
                      ),
                      const SizedBox(height: 26),
                      SectionHeader(
                        label: 'Paper presets',
                        trailing: '${frameColorPresets.length} tones',
                      ),
                      const SizedBox(height: 12),
                      _SwatchGrid(
                        selected: _color,
                        onSelected: _setColor,
                      ),
                    ],
                    const SizedBox(height: 22),
                    _TemplateColour(
                      color: widget.template.paper,
                      onTap: () => Navigator.of(context).pop(
                        FrameColorResult(
                          FramePaper.color(widget.template.paper),
                        ),
                      ),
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

/// One of the two background choices: a colour or a blurred photo.
class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label background',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            height: 46,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? palette.paper : palette.ink,
                ),
                const SizedBox(width: 8),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: AppText.button.copyWith(
                    color: selected ? palette.paper : palette.ink,
                    fontSize: 10,
                  ),
                  child: Text(label.toUpperCase()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The note shown in place of the colour sliders when the paper is a blur.
class _BlurNote extends StatelessWidget {
  const _BlurNote();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: palette.soft,
        shape: context.corners.shape(context.corners.tile),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.blur_on, size: 18, color: palette.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'The frame uses a soft, blurred copy of your photo. '
              'Nothing leaves the phone.',
              style: AppText.note.copyWith(color: palette.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled slider in a tile. The label and the value share one line above
/// the track, so the number reads as part of the label.
class _ToneSlider extends StatelessWidget {
  const _ToneSlider({
    required this.label,
    required this.value,
    required this.gradient,
    required this.valuePosition,
    required this.max,
    required this.onChanged,
    this.min = 0,
  });

  final String label;
  final String value;
  final Gradient gradient;
  final double valuePosition;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: ShapeDecoration(
        color: palette.soft,
        shape: context.corners.shape(context.corners.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Text(
                  label.toUpperCase(),
                  style: AppText.micro.copyWith(color: palette.inkSoft),
                ),
                const Spacer(),
                Text(
                  value,
                  style: AppText.weight(AppText.value, 500).copyWith(
                    color: palette.ink,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 0,
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    thumbColor: palette.ink,
                    overlayColor: palette.ink.withValues(alpha: 0.08),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 9,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 16,
                    ),
                  ),
                  child: Slider(
                    min: min,
                    max: max,
                    value: valuePosition.clamp(min, max),
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The paper colours in rows of five. The cells divide the column, so both
/// edges line up with the text above them.
class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.selected, required this.onSelected});

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 5;
        const gap = 10.0;
        final size = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final color in frameColorPresets)
              _Swatch(
                color: color,
                size: size,
                selected: color.toARGB32() == selected.toARGB32(),
                onTap: () => onSelected(color),
              ),
          ],
        );
      },
    );
  }
}

/// A paper colour. The selected paper gets a ring with a small gap, so the two
/// squircles stay concentric.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    const ring = 3.0;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Frame colour',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: size,
          height: size,
          padding: const EdgeInsets.all(ring),
          decoration: ShapeDecoration(
            shape: corners.shape(
              corners.within(14, 0),
              BorderSide(
                color: selected ? palette.ink : Colors.transparent,
                width: 1.5,
              ),
            ),
          ),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: color,
              shape: corners.shape(
                corners.within(14, ring),
                BorderSide(color: palette.ink.withValues(alpha: 0.12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet full-width action that returns the template's own paper.
class _TemplateColour extends StatelessWidget {
  const _TemplateColour({required this.color, required this.onTap});

  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: ShapeDecoration(
            color: palette.soft,
            shape: corners.shape(corners.tile),
          ),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: ShapeDecoration(
                  color: color,
                  shape: corners.shape(
                    5,
                    BorderSide(color: palette.ink.withValues(alpha: 0.16)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'USE THE TEMPLATE COLOUR',
                  style: AppText.button.copyWith(color: palette.ink),
                ),
              ),
              Icon(Icons.arrow_outward, size: 14, color: palette.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
