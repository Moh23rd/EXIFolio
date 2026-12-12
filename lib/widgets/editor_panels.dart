import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../screens/editor_text_sheet.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'frame_preview.dart';
import 'pressable.dart';

/// The four panels under the preview: designs, layout, text and paper.
enum EditorTab {
  templates('Templates'),
  layout('Layout'),
  content('Content'),
  colour('Colour');

  const EditorTab(this.label);

  final String label;
}

/// The tab row: one word per tab, and a rule that slides under the chosen one.
class EditorTabBar extends StatelessWidget {
  const EditorTabBar({super.key, required this.tab, required this.onTab});

  final EditorTab tab;
  final ValueChanged<EditorTab> onTab;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final last = EditorTab.values.length - 1;
    final spot = (tab.index / last) * 2 - 1;
    return SizedBox(
      height: 44,
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              children: [
                for (final value in EditorTab.values)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: value == tab,
                      label: '${value.label} tab',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTab(value),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 140),
                            curve: Curves.easeOut,
                            style: AppText.weight(
                              AppText.value,
                              value == tab ? 600 : 450,
                            ).copyWith(
                              color: value == tab
                                  ? palette.ink
                                  : palette.inkSoft,
                              fontSize: 13,
                            ),
                            child: Text(value.label),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment(spot, 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / EditorTab.values.length,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 2,
                      decoration: ShapeDecoration(
                        color: palette.ink,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The template designs, as pictures of the user's own photo.
///
/// The filter chips answer the one question the designs differ on: is the
/// caption on the photo or under it.
class EditorTemplatesPanel extends StatefulWidget {
  const EditorTemplatesPanel({
    super.key,
    required this.photo,
    required this.extraPhotos,
    required this.blurPhoto,
    required this.caption,
    required this.look,
    required this.paper,
    required this.aspect,
    required this.selectedId,
    required this.onSelect,
  });

  final ui.Image photo;
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameLook look;
  final FramePaper? paper;
  final double? aspect;
  final String selectedId;
  final ValueChanged<FrameTemplate> onSelect;

  @override
  State<EditorTemplatesPanel> createState() => _EditorTemplatesPanelState();
}

enum _Filter {
  all('All'),
  outside('Outside Photo'),
  inside('Inside Photo');

  const _Filter(this.label);

  final String label;
}

class _EditorTemplatesPanelState extends State<EditorTemplatesPanel> {
  _Filter _filter = _Filter.all;

  bool _isInside(FrameTemplate template) =>
      (widget.look.placement ?? template.captionPlacement) ==
      CaptionPlacement.overlayBottom;

  List<FrameTemplate> get _templates => switch (_filter) {
    _Filter.inside => [
      for (final template in frameTemplates)
        if (_isInside(template)) template,
    ],
    _Filter.outside => [
      for (final template in frameTemplates)
        if (!_isInside(template)) template,
    ],
    _ => frameTemplates,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final count = _templates.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            children: [
              for (final filter in _Filter.values) ...[
                if (filter != _Filter.all) const SizedBox(width: 6),
                _FilterChip(
                  label: filter.label,
                  selected: _filter == filter,
                  onTap: () => setState(() => _filter = filter),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: count == 0
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'No template puts the caption there.',
                      textAlign: TextAlign.center,
                      style: AppText.note.copyWith(color: palette.inkSoft),
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 620
                        ? 6
                        : constraints.maxWidth >= 460
                        ? 4
                        : 3;
                    return GridView.builder(
                      key: const Key('editor-templates'),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.66,
                          ),
                      itemCount: count,
                      itemBuilder: (context, index) {
                        final template = _templates[index];
                        return _TemplateCard(
                          template: template,
                          photo: widget.photo,
                          extraPhotos: widget.extraPhotos,
                          blurPhoto: widget.blurPhoto,
                          caption: widget.caption,
                          look: widget.look,
                          paper: widget.paper,
                          aspect: widget.aspect,
                          selected: template.id == widget.selectedId,
                          onTap: () => widget.onSelect(template),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: ShapeDecoration(
            color: selected ? palette.ink : palette.soft,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.value.copyWith(
                  color: selected ? palette.paper : palette.ink,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One design: the frame with the user's photo, and its name.
class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.photo,
    required this.extraPhotos,
    required this.blurPhoto,
    required this.caption,
    required this.look,
    required this.paper,
    required this.aspect,
    required this.selected,
    required this.onTap,
  });

  final FrameTemplate template;
  final ui.Image photo;
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameLook look;
  final FramePaper? paper;
  final double? aspect;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final corners = context.corners;
    return _CardShell(
      selected: selected,
      onTap: onTap,
      semanticsLabel: '${template.name} template',
      radius: corners.tile,
      label: template.name,
      child: FramePreview(
        photo: photo,
        extraPhotos: extraPhotos,
        blurPhoto: blurPhoto,
        caption: caption,
        template: template,
        paper: paper,
        aspect: aspect,
        look: look,
        shadow: false,
        cacheRaster: false,
      ),
    );
  }
}

/// The frame picture in a soft tile, with the name under it.
class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.selected,
    required this.onTap,
    required this.semanticsLabel,
    required this.child,
    required this.radius,
    required this.label,
  });

  final bool selected;
  final VoidCallback onTap;
  final String semanticsLabel;
  final Widget child;
  final double radius;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.all(3),
                  decoration: ShapeDecoration(
                    shape: corners.shape(
                      corners.within(radius, 3),
                      BorderSide(
                        color: selected ? palette.ink : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: palette.soft,
                      shape: corners.shape(corners.within(radius, 3)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Center(child: child),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.weight(AppText.value, selected ? 500 : 400)
                    .copyWith(
                      color: selected ? palette.ink : palette.inkSoft,
                      fontSize: 10.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the caption sits, the mark above it, and the frame tools that are not
/// text or paper.
class EditorLayoutPanel extends StatelessWidget {
  const EditorLayoutPanel({
    super.key,
    required this.placement,
    required this.placementEditable,
    required this.markEditable,
    required this.mark,
    required this.aspectLabel,
    required this.detailsLabel,
    required this.onPlacement,
    required this.onMark,
    required this.onAspect,
    required this.onDetails,
  });

  final CaptionPlacement placement;
  final bool placementEditable;
  final bool markEditable;
  final FrameMark mark;
  final String aspectLabel;
  final String detailsLabel;
  final ValueChanged<CaptionPlacement> onPlacement;
  final ValueChanged<FrameMark> onMark;
  final VoidCallback onAspect;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('editor-controls'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        const _PanelCaption('Caption'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Segment(
                label: 'Outside Photo',
                selected: placement == CaptionPlacement.belowPhoto,
                onTap: placementEditable
                    ? () => onPlacement(CaptionPlacement.belowPhoto)
                    : null,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _Segment(
                label: 'Inside Photo',
                selected: placement == CaptionPlacement.overlayBottom,
                onTap: placementEditable
                    ? () => onPlacement(CaptionPlacement.overlayBottom)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const _PanelCaption('Mark'),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final value in FrameMark.values) ...[
              if (value != FrameMark.none) const SizedBox(width: 6),
              Expanded(
                child: _MarkCard(
                  mark: value,
                  selected: mark == value,
                  onTap: markEditable ? () => onMark(value) : null,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        const _PanelCaption('Frame'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Tool(
                icon: Icons.aspect_ratio,
                label: 'Aspect ratio',
                value: aspectLabel,
                onTap: onAspect,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Tool(
                icon: Icons.edit_outlined,
                label: 'Photo details',
                value: detailsLabel,
                onTap: onDetails,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The text of the frame: how the lines line up, and every line the user can
/// type over, including the signature and the text box.
class EditorContentPanel extends StatelessWidget {
  const EditorContentPanel({
    super.key,
    required this.text,
    required this.signature,
    required this.textBox,
    required this.alignment,
    required this.onEdit,
    required this.onAlignment,
  });

  final FrameText text;
  final String? signature;
  final String? textBox;
  final CaptionAlignment alignment;
  final ValueChanged<EditorTextField> onEdit;
  final ValueChanged<CaptionAlignment> onAlignment;

  @override
  Widget build(BuildContext context) {
    final rows = <(EditorTextField, String?, String)>[
      (EditorTextField.headline, text.headline, 'From the file'),
      (EditorTextField.details, text.details, 'From the file'),
      (EditorTextField.date, text.date, 'From the file'),
      (EditorTextField.signature, signature, 'Add a signature'),
      (EditorTextField.textBox, textBox, 'Add a text box'),
    ];
    return ListView(
      key: const Key('editor-content'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        Row(
          children: [
            const Expanded(child: _PanelCaption('Alignment')),
            _AlignPick(
              icon: Icons.format_align_left,
              label: 'Align left',
              selected: alignment == CaptionAlignment.left,
              onTap: () => onAlignment(CaptionAlignment.left),
            ),
            const SizedBox(width: 4),
            _AlignPick(
              icon: Icons.format_align_center,
              label: 'Align centre',
              selected: alignment == CaptionAlignment.center,
              onTap: () => onAlignment(CaptionAlignment.center),
            ),
            const SizedBox(width: 4),
            _AlignPick(
              icon: Icons.format_align_right,
              label: 'Align right',
              selected: alignment == CaptionAlignment.right,
              onTap: () => onAlignment(CaptionAlignment.right),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 6) / 2;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var index = 0; index < rows.length; index++)
                  SizedBox(
                    width: index == rows.length - 1
                        ? constraints.maxWidth
                        : width,
                    child: _TextTile(
                      field: rows[index].$1,
                      value: rows[index].$2,
                      emptyLabel: rows[index].$3,
                      onTap: () => onEdit(rows[index].$1),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The paper: one colour, a blur of the photo, or the template colour.
class EditorColourPanel extends StatefulWidget {
  const EditorColourPanel({
    super.key,
    required this.paper,
    required this.templateColour,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  /// Null keeps the template paper.
  final FramePaper? paper;
  final Color templateColour;

  /// Called once before a change, so the editor can keep one undo step.
  final VoidCallback onStart;
  final ValueChanged<FramePaper?> onChanged;
  final VoidCallback onEnd;

  @override
  State<EditorColourPanel> createState() => _EditorColourPanelState();
}

class _EditorColourPanelState extends State<EditorColourPanel> {
  late HSLColor _hsl;
  late bool _blur;

  Color get _color => _hsl.toColor();

  FramePaper get _value =>
      _blur ? const FramePaper.blur() : FramePaper.color(_color);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant EditorColourPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paper != widget.paper) _sync();
  }

  void _sync() {
    final paper = widget.paper;
    _hsl = HSLColor.fromColor(paper?.color ?? widget.templateColour);
    _blur = paper?.blur ?? false;
  }

  void _pick(FramePaper? paper) {
    widget.onStart();
    setState(() {
      if (paper == null) {
        _hsl = HSLColor.fromColor(widget.templateColour);
        _blur = false;
      } else if (paper.blur) {
        _blur = true;
      } else {
        _blur = false;
        _hsl = HSLColor.fromColor(paper.color!);
      }
    });
    widget.onChanged(paper);
    widget.onEnd();
  }

  void _drag(double value, HSLColor Function(HSLColor, double) apply) {
    setState(() => _hsl = apply(_hsl, value));
    widget.onChanged(_value);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('editor-colour'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        Row(
          children: [
            Expanded(
              child: _Segment(
                label: 'Colour',
                selected: !_blur,
                onTap: _blur ? () => _pick(FramePaper.color(_color)) : null,
                dim: false,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _Segment(
                label: 'Blur',
                selected: _blur,
                onTap: _blur ? null : () => _pick(const FramePaper.blur()),
                dim: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_blur)
          const _BlurTile()
        else ...[
          _InkSlider(
            label: 'Hue',
            value: '${_hsl.hue.round()}°',
            position: _hsl.hue / 360,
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
            onStart: widget.onStart,
            onEnd: widget.onEnd,
            onChanged: (value) => _drag(
              value * 360,
              (hsl, hue) => hsl.withHue(hue),
            ),
          ),
          const SizedBox(height: 6),
          _InkSlider(
            label: 'Saturation',
            value: '${(_hsl.saturation * 100).round()}%',
            position: _hsl.saturation,
            gradient: LinearGradient(
              colors: [
                HSLColor.fromAHSL(1, _hsl.hue, 0, _hsl.lightness).toColor(),
                HSLColor.fromAHSL(1, _hsl.hue, 1, _hsl.lightness).toColor(),
              ],
            ),
            onStart: widget.onStart,
            onEnd: widget.onEnd,
            onChanged: (value) =>
                _drag(value, (hsl, sat) => hsl.withSaturation(sat)),
          ),
          const SizedBox(height: 6),
          _InkSlider(
            label: 'Lightness',
            value: '${(_hsl.lightness * 100).round()}%',
            position: (_hsl.lightness - 0.05) / 0.9,
            gradient: LinearGradient(
              colors: [
                Colors.black,
                HSLColor.fromAHSL(1, _hsl.hue, _hsl.saturation, 0.5).toColor(),
                Colors.white,
              ],
            ),
            onStart: widget.onStart,
            onEnd: widget.onEnd,
            onChanged: (value) => _drag(
              0.05 + value * 0.9,
              (hsl, light) => hsl.withLightness(light),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _ColourDot(
                  color: widget.templateColour,
                  selected: widget.paper == null,
                  label: 'Template colour',
                  onTap: () => _pick(null),
                ),
                const SizedBox(width: 10),
                for (final color in frameColorPresets) ...[
                  _ColourDot(
                    color: color,
                    selected:
                        widget.paper != null &&
                        !_blur &&
                        color.toARGB32() == _color.toARGB32(),
                    onTap: () => _pick(FramePaper.color(color)),
                  ),
                  const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PanelCaption extends StatelessWidget {
  const _PanelCaption(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppText.value.copyWith(
        color: context.palette.inkSoft,
        fontSize: 12,
      ),
    );
  }
}

/// One alignment choice: an icon only, on a 40 pt square.
class _AlignPick extends StatelessWidget {
  const _AlignPick({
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
    final corners = context.corners;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            width: 40,
            height: 36,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: corners.shape(10),
            ),
            child: Icon(
              icon,
              size: 17,
              color: selected ? palette.paper : palette.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

/// One compact slider: a label, the value, and a gradient track.
class _InkSlider extends StatelessWidget {
  const _InkSlider({
    required this.label,
    required this.value,
    required this.position,
    required this.gradient,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  final String label;
  final String value;
  final double position;
  final Gradient gradient;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: ShapeDecoration(
        color: palette.soft,
        shape: context.corners.shape(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: AppText.value.copyWith(
                color: palette.ink,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 46,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: gradient,
                        borderRadius: BorderRadius.circular(4),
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
                        enabledThumbRadius: 8,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 15,
                      ),
                    ),
                    child: Slider(
                      value: position.clamp(0, 1),
                      onChangeStart: (_) => onStart(),
                      onChanged: onChanged,
                      onChangeEnd: (_) => onEnd(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.weight(AppText.value, 500).copyWith(
                color: palette.inkSoft,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A paper colour in the strip. The chosen one gets a ring.
class _ColourDot extends StatelessWidget {
  const _ColourDot({
    required this.color,
    required this.selected,
    required this.onTap,
    this.label = 'Paper colour',
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 32,
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: ShapeDecoration(
            shape: corners.shape(
              11,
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
                8,
                BorderSide(color: palette.ink.withValues(alpha: 0.12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The note that explains the blur paper.
class _BlurTile extends StatelessWidget {
  const _BlurTile();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: palette.soft,
        shape: context.corners.shape(12),
      ),
      child: Row(
        children: [
          Icon(Icons.blur_on, size: 17, color: palette.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'A soft, blurred copy of the photo. Nothing leaves the phone.',
              style: AppText.note.copyWith(
                color: palette.inkSoft,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One half of the placement switch. A dim side still shows where the caption
/// would go, but the template sets it.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dim = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Dims a side that the template fixes and the user cannot change.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: dim && onTap == null ? 0.4 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 34,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: const StadiumBorder(),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  label,
                  style: AppText.value.copyWith(
                    color: selected ? palette.paper : palette.ink,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One mark combination: a dot and a short rule, drawn where they land.
class _MarkCard extends StatelessWidget {
  const _MarkCard({
    required this.mark,
    required this.selected,
    required this.onTap,
  });

  final FrameMark mark;
  final bool selected;

  /// A null leaves the row read only, for a design that sets its own mark.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final ink = selected ? palette.paper : palette.ink;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: '${mark.label} mark',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: onTap == null ? 0.4 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: corners.shape(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _MarkGlyph(mark: mark, color: ink),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    mark == FrameMark.none
                        ? 'None'
                        : mark.label.split(' ').first,
                    style: AppText.value.copyWith(color: ink, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkGlyph extends StatelessWidget {
  const _MarkGlyph({required this.mark, required this.color});

  final FrameMark mark;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const dot = 5.0;
    const line = 16.0;
    Widget dotBox() => Container(
      width: dot,
      height: dot,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    Widget lineBox() => Container(
      width: line,
      height: 1.5,
      color: color.withValues(alpha: 0.8),
    );
    final children = switch (mark) {
      FrameMark.none => [lineBox()],
      FrameMark.left => [dotBox(), const SizedBox(width: 4), lineBox()],
      FrameMark.right => [lineBox(), const SizedBox(width: 4), dotBox()],
      FrameMark.centre => [lineBox()],
    };
    return SizedBox(
      height: dot,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: children),
    );
  }
}

/// A frame tool: an icon, a name and what it is set to now.
class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: ShapeDecoration(
              color: palette.soft,
              shape: context.corners.shape(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: palette.ink),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: AppText.weight(AppText.value, 500).copyWith(
                      color: palette.ink,
                      fontSize: 10.5,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppText.value.copyWith(
                      color: palette.inkSoft,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of text the user can type over, in a small tile. The label names
/// the line and the value says what is set now.
class _TextTile extends StatelessWidget {
  const _TextTile({
    required this.field,
    required this.value,
    required this.emptyLabel,
    required this.onTap,
  });

  final EditorTextField field;
  final String? value;
  final String emptyLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final set = value != null && value!.trim().isNotEmpty;
    return Semantics(
      button: true,
      label: '${field.label}: ${set ? value : emptyLabel}',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 46,
            padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
            decoration: ShapeDecoration(
              color: palette.soft,
              shape: corners.shape(11),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  field.label,
                  maxLines: 1,
                  style: AppText.value.copyWith(
                    color: palette.inkSoft,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        set ? value! : emptyLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.value.copyWith(
                          color: set ? palette.ink : palette.inkSoft,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 15,
                      color: palette.inkSoft,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The photos of the batch, in one row. The first photo is the one the editor
/// opened with; a tap moves to another, a long press takes one out.
class EditorFilmstrip extends StatelessWidget {
  const EditorFilmstrip({
    super.key,
    required this.photos,
    required this.selected,
    required this.busy,
    required this.onSelect,
    required this.onAdd,
    required this.onRemove,
  });

  final List<ui.Image> photos;
  final int selected;
  final bool busy;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  static const maxPhotos = 6;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return SizedBox(
      height: 58,
      child: ListView(
        key: const Key('editor-filmstrip'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (var index = 0; index < photos.length; index++) ...[
            if (index > 0) const SizedBox(width: 6),
            Semantics(
              button: true,
              selected: index == selected,
              label: 'Photo ${index + 1} of ${photos.length}',
              child: Pressable(
                child: GestureDetector(
                  onTap: () => onSelect(index),
                  onLongPress: photos.length > 1 && index > 0
                      ? () => onRemove(index)
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 50,
                    height: 50,
                    padding: const EdgeInsets.all(2),
                    decoration: ShapeDecoration(
                      shape: corners.shape(
                        13,
                        BorderSide(
                          color: index == selected
                              ? palette.ink
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: RawImage(image: photos[index], fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (photos.length < maxPhotos) ...[
            const SizedBox(width: 6),
            Semantics(
              button: true,
              label: 'Add a photo',
              child: Pressable(
                child: GestureDetector(
                  key: const Key('editor-add-photo'),
                  onTap: busy ? null : onAdd,
                  child: Container(
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: palette.soft,
                      shape: corners.shape(
                        13,
                        BorderSide(
                          color: palette.ink.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    child: busy
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.4,
                              valueColor: AlwaysStoppedAnimation(
                                palette.inkSoft,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.add,
                            size: 18,
                            color: palette.inkSoft,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The fixed bar at the foot of the editor: reset on the left, share and save
/// on the right. The icons are bare glyphs, so the save pill is the one strong
/// shape in the bar.
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.onReset,
    required this.onShare,
    required this.onSave,
    required this.saveLabel,
    this.saving = false,
    this.canReset = true,
  });

  final VoidCallback onReset;
  final VoidCallback onShare;
  final VoidCallback? onSave;
  final String saveLabel;
  final bool saving;
  final bool canReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 16, 8),
      child: Row(
        children: [
          _BarIcon(
            key: const Key('editor-reset'),
            icon: Icons.restart_alt,
            tooltip: 'Reset the edits',
            onTap: canReset ? onReset : null,
          ),
          const Spacer(),
          _BarIcon(
            key: const Key('editor-share'),
            icon: Icons.share,
            tooltip: 'Share the frame',
            onTap: onShare,
          ),
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: saveLabel,
            child: Pressable(
              child: GestureDetector(
                key: const Key('editor-save'),
                onTap: saving ? null : onSave,
                child: Container(
                  height: 44,
                  width: 116,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: palette.ink,
                    shape: const StadiumBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (saving)
                        SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.4,
                            valueColor: AlwaysStoppedAnimation(palette.paper),
                          ),
                        )
                      else
                        Icon(
                          Icons.download_rounded,
                          size: 17,
                          color: palette.paper,
                        ),
                      const SizedBox(width: 7),
                      Text(
                        saveLabel,
                        style: AppText.button.copyWith(
                          color: palette.paper,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        child: Pressable(
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 100),
              opacity: onTap == null ? 0.32 : 1,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 21, color: palette.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
