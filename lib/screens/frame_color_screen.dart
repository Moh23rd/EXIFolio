import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/editor_workbench.dart';
import '../widgets/frame_preview.dart';
import '../widgets/full_frame_view.dart';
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
    this.blurPhoto,
    this.alignment,
    this.paper,
    this.aspect,
  });

  final ui.Image photo;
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              title: 'Frame colour',
              trailing: TextAction(
                label: 'Done',
                onPressed: () =>
                    Navigator.of(context).pop(FrameColorResult(_paper)),
              ),
            ),
            Expanded(
              child: EditorWorkbench(
                previewKey: const Key('colour-preview'),
                preview: FramePreview(
                  photo: widget.photo,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: _paper,
                  aspect: widget.aspect,
                ),
                fullPreview: FullFrameScreen(
                  photo: widget.photo,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  template: widget.template,
                  alignment: widget.alignment,
                  paper: _paper,
                  aspect: widget.aspect,
                ),
                status: _blur ? 'Paper · Blur' : 'Paper · Colour',
                controls: PageScroll(
                  key: const Key('colour-controls'),
                  maxWidth: 560,
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
                  children: [
                    Text(
                      'BACKGROUND',
                      style: AppText.label.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 22),
                    if (_blur)
                      Text(
                        'The frame uses a soft, blurred copy of your photo.',
                        style: AppText.body.copyWith(color: palette.inkSoft),
                      )
                    else ...[
                      Text(
                        'HUE',
                        style: AppText.label.copyWith(color: palette.inkSoft),
                      ),
                      const SizedBox(height: 4),
                      _GradientSlider(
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
                        value: _hsl.hue,
                        max: 360,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withHue(value)),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'SATURATION',
                        style: AppText.label.copyWith(color: palette.inkSoft),
                      ),
                      const SizedBox(height: 4),
                      _GradientSlider(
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
                        value: _hsl.saturation,
                        max: 1,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withSaturation(value)),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'LIGHTNESS',
                        style: AppText.label.copyWith(color: palette.inkSoft),
                      ),
                      const SizedBox(height: 4),
                      _GradientSlider(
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
                        value: _hsl.lightness,
                        max: 0.95,
                        min: 0.05,
                        onChanged: (value) =>
                            setState(() => _hsl = _hsl.withLightness(value)),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'PAPER PRESETS',
                        style: AppText.label.copyWith(color: palette.inkSoft),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final color in frameColorPresets)
                            _Swatch(
                              color: color,
                              selected: color.toARGB32() == _color.toARGB32(),
                              onTap: () => _setColor(color),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 26),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextAction(
                        label: 'Use the template colour',
                        onPressed: () => Navigator.of(context).pop(
                          FrameColorResult(
                            FramePaper.color(widget.template.paper),
                          ),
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
    final radius = context.corners.inside(10);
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
              color: selected ? palette.ink : Colors.transparent,
              shape: context.corners.shape(
                radius,
                BorderSide(
                  color: selected ? palette.ink : palette.hairline,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? palette.paper : palette.ink,
                ),
                const SizedBox(width: 8),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: AppText.button.copyWith(
                    color: selected ? palette.paper : palette.ink,
                    fontSize: 11,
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

class _GradientSlider extends StatelessWidget {
  const _GradientSlider({
    required this.gradient,
    required this.value,
    required this.max,
    required this.onChanged,
    this.min = 0,
  });

  final Gradient gradient;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                gradient: gradient,
                border: Border.all(color: palette.hairline),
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
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            ),
            child: Slider(
              min: min,
              max: max,
              value: value.clamp(min, max),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Frame colour',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? palette.ink : palette.hairline,
              width: selected ? 2 : 1,
            ),
          ),
        ),
      ),
    );
  }
}
