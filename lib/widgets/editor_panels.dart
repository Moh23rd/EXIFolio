import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_look.dart';
import '../frames/frame_palette.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../screens/editor_text_sheet.dart';
import '../settings/custom_templates.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'frame_preview.dart';
import 'padded_fade.dart';
import 'pixel_scroll.dart';
import 'pressable.dart';
import 'scroll_fade.dart';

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
      height: 40,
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
                            style:
                                AppText.weight(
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
class EditorTemplatesPanel extends StatelessWidget {
  const EditorTemplatesPanel({
    super.key,
    required this.photo,
    required this.extraPhotos,
    required this.blurPhoto,
    required this.caption,
    required this.look,
    required this.paper,
    required this.palette,
    required this.aspect,
    required this.selectedId,
    required this.onSelect,
    required this.favouriteIds,
    required this.onFavourite,
    required this.customTemplates,
    required this.selectedCustomId,
    required this.onSelectCustom,
    required this.onManageCustom,
  });

  final ui.Image photo;
  final List<ui.Image?> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameLook look;
  final FramePaper? paper;
  final FramePalette palette;
  final double? aspect;
  final String selectedId;
  final ValueChanged<FrameTemplate> onSelect;
  final Set<String> favouriteIds;
  final ValueChanged<FrameTemplate> onFavourite;

  /// The user's own saved templates, in their saved order.
  final List<CustomTemplate> customTemplates;
  final String? selectedCustomId;
  final ValueChanged<CustomTemplate> onSelectCustom;
  final ValueChanged<CustomTemplate> onManageCustom;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620
            ? 6
            : constraints.maxWidth >= 460
            ? 4
            : 3;
        final ordered = [
          ...frameTemplates.where((t) => favouriteIds.contains(t.id)),
          ...frameTemplates.where((t) => !favouriteIds.contains(t.id)),
        ];
        return GridView.builder(
          key: const Key('editor-templates'),
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.7,
          ),
          itemCount: customTemplates.length + ordered.length,
          itemBuilder: (context, index) {
            if (index < customTemplates.length) {
              final item = customTemplates[index];
              final base = frameTemplates.firstWhere(
                (t) => t.id == item.templateId,
                orElse: () => paperTemplate,
              );
              return _TemplateCard(
                template: base,
                label: item.name,
                photo: photo,
                extraPhotos: extraPhotos,
                blurPhoto: blurPhoto,
                caption: caption,
                look: item.look,
                paper: item.paper,
                palette: palette,
                aspect: item.aspect,
                alignment: item.alignment,
                selected: item.id == selectedCustomId,
                badge: Icons.bookmark_rounded,
                hint: 'Long press to rename or delete this template',
                onTap: () => onSelectCustom(item),
                onLongPress: () => onManageCustom(item),
              );
            }
            final template = ordered[index - customTemplates.length];
            final favourite = favouriteIds.contains(template.id);
            return _TemplateCard(
              template: template,
              photo: photo,
              extraPhotos: extraPhotos,
              blurPhoto: blurPhoto,
              caption: caption,
              look: look,
              paper: paper,
              palette: palette,
              aspect: aspect,
              selected: template.id == selectedId && selectedCustomId == null,
              badge: favourite ? Icons.star_rounded : null,
              hint: favourite
                  ? 'Long press to remove from favourites'
                  : 'Long press to add to favourites',
              onTap: () => onSelect(template),
              onLongPress: () => onFavourite(template),
            );
          },
        );
      },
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
    required this.palette,
    required this.aspect,
    required this.selected,
    required this.onTap,
    this.alignment,
    this.label,
    this.badge,
    this.hint,
    this.onLongPress,
  });

  final FrameTemplate template;
  final ui.Image photo;
  final List<ui.Image?> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameLook look;
  final FramePaper? paper;
  final FramePalette palette;
  final double? aspect;
  final CaptionAlignment? alignment;
  final String? label;
  final bool selected;
  final IconData? badge;
  final String? hint;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final corners = context.corners;
    final title = label ?? template.name;
    return _CardShell(
      selected: selected,
      badge: badge,
      hint: hint,
      onTap: onTap,
      onLongPress: onLongPress,
      semanticsLabel: '$title template',
      radius: corners.tile,
      label: title,
      child: FramePreview(
        photo: photo,
        extraPhotos: extraPhotos,
        blurPhoto: blurPhoto,
        caption: caption,
        template: template,
        paper: paper,
        palette: palette,
        aspect: aspect,
        alignment: alignment,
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
    required this.badge,
    required this.hint,
    required this.onTap,
    required this.onLongPress,
    required this.semanticsLabel,
    required this.child,
    required this.radius,
    required this.label,
  });

  final bool selected;
  final IconData? badge;
  final String? hint;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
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
      hint: hint,
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (badge != null) ...[
                    Icon(
                      badge,
                      size: 11,
                      color: selected ? palette.ink : palette.inkSoft,
                    ),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.weight(AppText.value, selected ? 500 : 400)
                          .copyWith(
                            color: selected ? palette.ink : palette.inkSoft,
                            fontSize: 10.5,
                          ),
                    ),
                  ),
                ],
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
    required this.border,
    required this.defaultBorder,
    required this.onPlacement,
    required this.onMark,
    required this.onAspect,
    required this.onDetails,
    required this.onBorderStart,
    required this.onBorderChanged,
    required this.onBorderEnd,
  });

  final CaptionPlacement placement;
  final bool placementEditable;
  final bool markEditable;
  final FrameMark mark;
  final String aspectLabel;
  final String detailsLabel;

  /// The user's border width. Null keeps [defaultBorder].
  final double? border;
  final double defaultBorder;

  final ValueChanged<CaptionPlacement> onPlacement;
  final ValueChanged<FrameMark> onMark;
  final VoidCallback onAspect;
  final VoidCallback onDetails;
  final VoidCallback onBorderStart;
  final ValueChanged<double> onBorderChanged;
  final VoidCallback onBorderEnd;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _PanelScroll(
      key: const Key('editor-controls'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final caption = _group(
            'Caption',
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
          );
          final marks = _group(
            'Mark',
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
          );
          final aspectTool = _Tool(
            icon: Icons.aspect_ratio_rounded,
            label: 'Aspect ratio',
            value: aspectLabel,
            onTap: onAspect,
          );
          final detailsTool = _Tool(
            icon: Icons.edit_rounded,
            label: 'Photo details',
            value: detailsLabel,
            onTap: onDetails,
          );
          final borderValue = (border ?? defaultBorder).clamp(
            0.0,
            maxBorderFraction,
          );
          final borderSlider = Semantics(
            label: 'Border width',
            value: '${(borderValue * 100).round()}%',
            child: _InkSlider(
              key: const Key('border-slider'),
              label: 'Border',
              value: '${(borderValue * 100).round()}%',
              position: borderValue / maxBorderFraction,
              gradient: LinearGradient(
                colors: [
                  palette.ink.withValues(alpha: 0.12),
                  palette.ink.withValues(alpha: 0.55),
                ],
              ),
              onStart: onBorderStart,
              onChanged: onBorderChanged,
              onEnd: onBorderEnd,
            ),
          );
          final tools = _group(
            'Frame',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: aspectTool),
                    const SizedBox(width: 6),
                    Expanded(child: detailsTool),
                  ],
                ),
                const SizedBox(height: 6),
                borderSlider,
              ],
            ),
          );
          if (constraints.maxWidth < 440) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                caption,
                const SizedBox(height: 8),
                marks,
                const SizedBox(height: 8),
                tools,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [caption, const SizedBox(height: 12), marks],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _group(
                  'Frame',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      aspectTool,
                      const SizedBox(height: 6),
                      detailsTool,
                      const SizedBox(height: 6),
                      borderSlider,
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _group(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_PanelCaption(label), const SizedBox(height: 5), child],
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
    required this.noExif,
    required this.onEdit,
    required this.onAlignment,
    required this.onHideNoExif,
    this.baseHeadline,
    this.baseDetails = '',
    this.baseDate,
    this.defaultHeadline,
    this.defaultSignature,
    this.showDetails = true,
    this.showDate = true,
    this.showAlignment = true,
  });

  final FrameText text;
  final String? signature;
  final String? textBox;

  /// The words from the file under the user's typed text.
  final String? baseHeadline;
  final String baseDetails;
  final String? baseDate;

  /// The words a handwritten template writes when the user has not typed
  /// over them.
  final String? defaultHeadline;
  final String? defaultSignature;

  /// Some layouts do not print every line, so the panel hides the controls
  /// that would change nothing in the frame.
  final bool showDetails;
  final bool showDate;
  final bool showAlignment;

  final CaptionAlignment alignment;

  /// True when the file has no camera data and the frame prints the
  /// "No EXIF camera data" line in its place.
  final bool noExif;

  final ValueChanged<EditorTextField> onEdit;
  final ValueChanged<CaptionAlignment> onAlignment;

  /// Takes the "No EXIF camera data" line off the frame, or puts it back.
  final VoidCallback onHideNoExif;

  @override
  Widget build(BuildContext context) {
    final hidden = text.details != null && text.details!.trim().isEmpty;
    final typedCaption =
        text.details != null && text.details!.trim().isNotEmpty;
    final headline = text.headline ?? baseHeadline ?? defaultHeadline;
    final headlineEmpty = text.headline != null && text.headline!.trim().isEmpty
        ? 'Cleared'
        : (baseHeadline?.trim().isNotEmpty ?? false)
        ? 'From the file'
        : (defaultHeadline?.trim().isNotEmpty ?? false)
        ? 'Template caption'
        : 'Add a headline';
    final detailsValue = hidden ? '' : (text.details ?? baseDetails);
    final detailsEmpty = hidden
        ? 'Hidden'
        : (noExif
              ? FrameCaption.noExif
              : (baseDetails.trim().isEmpty
                    ? 'Add a caption'
                    : 'From the file'));
    final dateOverride = text.date;
    final dateCleared = dateOverride != null && dateOverride.trim().isEmpty;
    final dateValue = dateCleared ? '' : (dateOverride ?? baseDate ?? '');
    final script = signature ?? defaultSignature;
    final rows = <(EditorTextField, String?, String)>[
      (EditorTextField.headline, headline, headlineEmpty),
      if (showDetails) (EditorTextField.details, detailsValue, detailsEmpty),
      if (showDate)
        (
          EditorTextField.date,
          dateValue,
          dateCleared ? 'Cleared' : 'Add a date',
        ),
      (
        EditorTextField.signature,
        script,
        signature != null && signature!.trim().isEmpty
            ? 'Cleared'
            : 'Add a signature',
      ),
      (EditorTextField.textBox, textBox, 'Add a text box'),
    ];
    return _PanelScroll(
      key: const Key('editor-content'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showAlignment) ...[
            Row(
              children: [
                const Expanded(child: _PanelCaption('Alignment')),
                _AlignPick(
                  icon: Icons.format_align_left_rounded,
                  label: 'Align left',
                  selected: alignment == CaptionAlignment.left,
                  onTap: () => onAlignment(CaptionAlignment.left),
                ),
                const SizedBox(width: 4),
                _AlignPick(
                  icon: Icons.format_align_center_rounded,
                  label: 'Align centre',
                  selected: alignment == CaptionAlignment.center,
                  onTap: () => onAlignment(CaptionAlignment.center),
                ),
                const SizedBox(width: 4),
                _AlignPick(
                  icon: Icons.format_align_right_rounded,
                  label: 'Align right',
                  selected: alignment == CaptionAlignment.right,
                  onTap: () => onAlignment(CaptionAlignment.right),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 540 ? 3 : 2;
              const gap = 6.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final row in rows) ...[
                    SizedBox(
                      width: row.$1 == EditorTextField.textBox
                          ? constraints.maxWidth
                          : width,
                      child: _TextTile(
                        field: row.$1,
                        value: row.$2,
                        emptyLabel: row.$3,
                        onTap: () => onEdit(row.$1),
                      ),
                    ),
                    // A photo with no camera data prints a stand-in line. The
                    // switch sits under the Caption tile, so it is in reach
                    // the moment the tab opens; a typed caption replaces it.
                    if (row.$1 == EditorTextField.details &&
                        noExif &&
                        !typedCaption)
                      SizedBox(
                        width: constraints.maxWidth,
                        child: _OptionTile(
                          key: const Key('no-exif-option'),
                          label: "Hide '${FrameCaption.noExif}'",
                          value: hidden,
                          onTap: onHideNoExif,
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One on/off option, in the same soft tile as the text lines. The switch
/// shows the state, and the whole tile is the target.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      toggled: value,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: ShapeDecoration(
            color: palette.soft,
            shape: corners.shape(11),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.value.copyWith(
                    color: palette.ink,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                width: 38,
                height: 22,
                padding: const EdgeInsets.all(3),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: ShapeDecoration(
                  color: value
                      ? palette.ink
                      : palette.ink.withValues(alpha: 0.16),
                  shape: const StadiumBorder(),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: value
                        ? palette.paper
                        : palette.ink.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The paper: one colour, a blur of the photo, or the template colour.
class EditorColourPanel extends StatefulWidget {
  const EditorColourPanel({
    super.key,
    required this.paper,
    required this.templatePaper,
    required this.templateColour,
    required this.photoPalette,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  /// Null keeps the template paper.
  final FramePaper? paper;

  /// The paper the design starts with, so the panel shows a blur that comes
  /// from the design and not from the user.
  final FramePaper? templatePaper;
  final Color templateColour;

  /// The colours of the photo, for the adaptive paper and its swatches.
  final FramePalette photoPalette;

  /// Called once before a change, so the editor can keep one undo step.
  final VoidCallback onStart;
  final ValueChanged<FramePaper?> onChanged;
  final VoidCallback onEnd;

  @override
  State<EditorColourPanel> createState() => _EditorColourPanelState();
}

/// The three pages of the colour panel. The page stays where the user put it:
/// a photo colour picked on the Adaptive page leaves that page open, so the
/// next colour is one tap away. The Colour tab holds the hue, saturation and
/// lightness sliders for the chosen colour.
enum _ColourView { colour, blur, adaptive }

class _EditorColourPanelState extends State<EditorColourPanel> {
  /// The panel's own scroll, so a mode change can start from the top.
  final ScrollController _scroll = PixelScrollController();

  /// The hex field. It shows the chosen colour and accepts a new one.
  final TextEditingController _hex = TextEditingController();

  late HSLColor _hsl;
  late _ColourView _view;
  late double _strength;

  /// True while the next [widget.paper] update is the echo of this panel's
  /// own change. The panel keeps its page and its values then; a paper changed
  /// from outside, by undo, reset or another template, brings its own page.
  bool _own = false;

  Color get _color => _hsl.toColor();

  FramePaper? get _templatePaper => widget.templatePaper;

  FramePaper get _value => switch (_view) {
    _ColourView.adaptive => const FramePaper.adaptive(),
    _ColourView.blur => FramePaper.blur(strength: _strength),
    _ColourView.colour => FramePaper.color(_color),
  };

  /// The solid paper colour the user picked. Null for the template, blur and
  /// adaptive papers, which print none of the swatches as chosen.
  Color? get _solid {
    final paper = widget.paper;
    return paper != null && !paper.adaptive && !paper.blur ? paper.color : null;
  }

  /// The page a paper belongs to.
  static _ColourView _viewFor(FramePaper? paper) => paper?.adaptive == true
      ? _ColourView.adaptive
      : (paper?.blur == true ? _ColourView.blur : _ColourView.colour);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _hex.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant EditorColourPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final own = _own;
    _own = false;
    if (own) return;
    if (oldWidget.paper != widget.paper ||
        oldWidget.templatePaper != widget.templatePaper) {
      _sync();
    }
  }

  void _sync() {
    final paper = widget.paper ?? _templatePaper;
    _view = _viewFor(paper);
    _hsl = HSLColor.fromColor(widget.paper?.color ?? widget.templateColour);
    _strength = paper?.blur == true
        ? paper!.strength
        : FramePaper.defaultBlurStrength;
    _hex.text = _hexText(_color);
  }

  /// Sends a paper to the editor and marks the update as this panel's own.
  void _send(FramePaper? paper) {
    _own = true;
    widget.onChanged(paper);
  }

  /// Uses [paper] as the paper. [samePage] keeps the Adaptive page open when
  /// the paper is one of the photo colours picked there.
  void _pick(FramePaper? paper, {bool samePage = false}) {
    widget.onStart();
    // The pages differ in height. Start at the top, so a shorter page can
    // never clamp the scroll and shift under the thumb.
    final next = samePage && _view == _ColourView.adaptive
        ? _ColourView.adaptive
        : _viewFor(paper ?? _templatePaper);
    if (next != _view && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    HSLColor? hsl;
    double? strength;
    if (paper == null) {
      hsl = HSLColor.fromColor(widget.templateColour);
      strength = _templatePaper?.strength ?? FramePaper.defaultBlurStrength;
    } else if (paper.adaptive) {
      hsl = HSLColor.fromColor(widget.photoPalette.paper);
    } else if (paper.blur) {
      strength = paper.strength;
    } else {
      hsl = HSLColor.fromColor(paper.color!);
    }
    setState(() {
      _view = next;
      if (hsl != null) _hsl = hsl;
      if (strength != null) _strength = strength;
      _hex.text = _hexText(_color);
    });
    _send(paper);
    widget.onEnd();
  }

  void _pickAdaptive() {
    widget.onStart();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _view = _ColourView.adaptive;
      _hsl = HSLColor.fromColor(widget.photoPalette.paper);
      _hex.text = _hexText(_color);
    });
    _send(const FramePaper.adaptive());
    widget.onEnd();
  }

  void _drag(double value, HSLColor Function(HSLColor, double) apply) {
    setState(() {
      _hsl = apply(_hsl, value);
      _hex.text = _hexText(_color);
    });
    _send(_value);
  }

  void _dragStrength(double value) {
    setState(() => _strength = value);
    _send(FramePaper.blur(strength: value));
  }

  static String _hexText(Color colour) =>
      '#${(colour.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// Applies a hex colour as soon as six digits are present. A leading # is
  /// optional, so a pasted code works too.
  void _applyHex(String raw) {
    final text = raw.trim().replaceFirst('#', '');
    if (text.length != 6) return;
    final value = int.tryParse(text, radix: 16);
    if (value == null) return;
    final colour = Color(0xFF000000 | value);
    if (_view == _ColourView.colour && colour.toARGB32() == _color.toARGB32()) {
      return;
    }
    _pick(FramePaper.color(colour));
  }

  Widget _hexField() {
    final palette = context.palette;
    final radius = BorderRadius.circular(context.corners.continuous ? 12 : 2);
    return Row(
      children: [
        SizedBox(
          width: 74,
          child: Text(
            'Hex',
            style: AppText.value.copyWith(color: palette.ink, fontSize: 12.5),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 40,
            child: TextField(
              key: const Key('colour-hex'),
              controller: _hex,
              style: AppText.value.copyWith(
                color: palette.ink,
                fontSize: 12.5,
                letterSpacing: 0.8,
              ),
              cursorColor: palette.ink,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F#]')),
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: _applyHex,
              onSubmitted: _applyHex,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: palette.soft,
                hintText: '#F0E24C',
                hintStyle: AppText.value.copyWith(
                  color: palette.inkSoft.withValues(alpha: 0.7),
                  fontSize: 12.5,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide(color: palette.ink, width: 1.2),
                ),
                border: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _PanelScroll(
      key: const Key('editor-colour'),
      controller: _scroll,
      maxWidth: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: const Key('colour-modes'),
            children: [
              Expanded(
                child: _Segment(
                  label: 'Colour',
                  selected: _view == _ColourView.colour,
                  onTap: _view == _ColourView.colour
                      ? null
                      : () => _pick(FramePaper.color(_color)),
                  dim: false,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _Segment(
                  label: 'Blur',
                  selected: _view == _ColourView.blur,
                  onTap: _view == _ColourView.blur
                      ? null
                      : () => _pick(FramePaper.blur(strength: _strength)),
                  dim: false,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _Segment(
                  label: 'Adaptive',
                  selected: _view == _ColourView.adaptive,
                  // A photo colour picked on this page keeps it open, so the
                  // next one is a tap away. Tapping Adaptive again brings the
                  // adaptive paper itself back.
                  onTap:
                      _view == _ColourView.adaptive &&
                          ((widget.paper ?? _templatePaper)?.adaptive ?? false)
                      ? null
                      : _pickAdaptive,
                  dim: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Only the mode in use takes space, so the blur page leaves no empty
          // room under its words. The cross-fade animates the height too. The
          // scroll went to the top before this change, so a shorter page cannot
          // clamp and jump.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) =>
                PaddedFadeTransition(opacity: animation, child: child),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: _view == _ColourView.adaptive
                ? _adaptivePage()
                : AnimatedCrossFade(
                    key: const ValueKey('colour-blur'),
                    duration: const Duration(milliseconds: 220),
                    sizeCurve: Curves.easeOutCubic,
                    crossFadeState: _view == _ColourView.blur
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    alignment: Alignment.topCenter,
                    // Size to the page in use, so the short blur page takes less room
                    // and the panel can close the gap under it.
                    layoutBuilder: _modeStack,
                    // The cross fade layers clip to the bounds they paint, so
                    // each page carries its own ground inside the layer.
                    firstChild: IgnorePointer(
                      ignoring: _view != _ColourView.colour,
                      child: PaperGround(
                        child: Column(
                          key: const Key('colour-page'),
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                            const SizedBox(height: 4),
                            _InkSlider(
                              label: 'Saturation',
                              value: '${(_hsl.saturation * 100).round()}%',
                              position: _hsl.saturation,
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
                              onStart: widget.onStart,
                              onEnd: widget.onEnd,
                              onChanged: (value) => _drag(
                                value,
                                (hsl, sat) => hsl.withSaturation(sat),
                              ),
                            ),
                            const SizedBox(height: 4),
                            _InkSlider(
                              label: 'Lightness',
                              value: '${(_hsl.lightness * 100).round()}%',
                              position: (_hsl.lightness - 0.05) / 0.9,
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
                              onStart: widget.onStart,
                              onEnd: widget.onEnd,
                              onChanged: (value) => _drag(
                                0.05 + value * 0.9,
                                (hsl, light) => hsl.withLightness(light),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _dots(),
                            const SizedBox(height: 8),
                            _hexField(),
                          ],
                        ),
                      ),
                    ),
                    secondChild: IgnorePointer(
                      ignoring: _view != _ColourView.blur,
                      child: PaperGround(
                        child: Column(
                          key: const Key('blur-page'),
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _InkSlider(
                              label: 'Intensity',
                              value: '${(_strength * 100).round()}%',
                              position: _strength,
                              gradient: LinearGradient(
                                colors: [palette.soft, palette.inkSoft],
                              ),
                              onStart: widget.onStart,
                              onEnd: widget.onEnd,
                              onChanged: _dragStrength,
                            ),
                            const SizedBox(height: 10),
                            _dots(),
                            const SizedBox(height: 8),
                            Text(
                              'The border is a soft copy of the photo. Drag the '
                              'intensity to make it softer or sharper.',
                              style: AppText.note.copyWith(
                                color: palette.inkSoft,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  /// The adaptive paper: the five colours of the photo, and how they are used.
  Widget _adaptivePage() {
    final palette = context.palette;
    final colours = widget.photoPalette.swatches;
    final solid = _solid?.toARGB32();
    return Column(
      key: const ValueKey('adaptive'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          key: const Key('adaptive-swatches'),
          children: [
            for (var index = 0; index < colours.length; index++) ...[
              if (index > 0) const SizedBox(width: 6),
              _ColourDot(
                color: colours[index],
                selected: solid == colours[index].toARGB32(),
                label: 'Use photo colour ${index + 1}',
                onTap: () =>
                    _pick(FramePaper.color(colours[index]), samePage: true),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Tap a photo colour to use it as the paper. The Adaptive design '
          'prints these five colours at its foot. Stay here to pick another, '
          'or open Colour for hue, saturation and lightness.',
          style: AppText.note.copyWith(
            color: palette.inkSoft,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        _dots(),
      ],
    );
  }

  /// The page in use sets the height; the page that fades out keeps its own
  /// height, so a shorter page can shrink the stage.
  static Widget _modeStack(
    Widget top,
    Key topKey,
    Widget bottom,
    Key bottomKey,
  ) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          child: KeyedSubtree(key: bottomKey, child: bottom),
        ),
        KeyedSubtree(key: topKey, child: top),
      ],
    );
  }

  /// The paper colours, in one row that fades at its edge. It stays visible in
  /// both modes, so the user can leave the blur for a solid paper in one tap.
  Widget _dots() {
    return SizedBox(
      height: 32,
      child: ScrollFade(
        axis: Axis.horizontal,
        extent: 28,
        trailingHint: true,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 18),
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
                selected: _solid?.toARGB32() == color.toARGB32(),
                onTap: () => _pick(FramePaper.color(color)),
              ),
              const SizedBox(width: 10),
            ],
          ],
        ),
      ),
    );
  }
}

/// The body of a controls panel. It keeps one reading width, centres short
/// content in the panel, and scrolls when the window is short.
class _PanelScroll extends StatefulWidget {
  const _PanelScroll({
    super.key,
    required this.child,
    this.maxWidth = 620,
    this.controller,
  });

  final Widget child;
  final double maxWidth;
  final ScrollController? controller;

  @override
  State<_PanelScroll> createState() => _PanelScrollState();
}

class _PanelScrollState extends State<_PanelScroll> {
  /// Used when the panel does not pass its own controller.
  final PixelScrollController _own = PixelScrollController();

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          controller: widget.controller ?? _own,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 20),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                child: widget.child,
              ),
            ),
          ),
        );
      },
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
        fontSize: 11,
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
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: corners.shape(11),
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
    super.key,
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
      height: 40,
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
              style: AppText.value.copyWith(color: palette.ink, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 40,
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
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: corners.shape(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _MarkGlyph(mark: mark, color: ink),
                const SizedBox(height: 4),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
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
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: ShapeDecoration(
              color: palette.soft,
              shape: context.corners.shape(12),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: palette.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.weight(
                          AppText.value,
                          500,
                        ).copyWith(color: palette.ink, fontSize: 10.5),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.value.copyWith(
                          color: palette.inkSoft,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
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
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.fromLTRB(10, 5, 4, 5),
            decoration: ShapeDecoration(
              color: palette.soft,
              shape: corners.shape(11),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                      Icons.chevron_right_rounded,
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

/// The floating actions at the foot of the editor: undo and the full preview
/// on the left, reset, share and save on the right. Each action is a soft
/// circle on the page, with no bar and no border around it.
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.onReset,
    required this.onShare,
    required this.onSave,
    required this.onUndo,
    required this.onPreview,
    required this.saveLabel,
    this.canUndo = false,
    this.saving = false,
    this.canReset = true,
  });

  final VoidCallback onReset;
  final VoidCallback onShare;
  final VoidCallback? onSave;
  final VoidCallback onUndo;
  final VoidCallback onPreview;
  final String saveLabel;
  final bool canUndo;
  final bool saving;
  final bool canReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Row(
        children: [
          _FloatAction(
            key: const Key('editor-undo'),
            icon: Icons.undo_rounded,
            tooltip: 'Undo',
            onTap: canUndo ? onUndo : null,
          ),
          const SizedBox(width: 8),
          _FloatAction(
            key: const Key('editor-full-preview'),
            icon: Icons.open_in_full_rounded,
            tooltip: 'Open full preview',
            onTap: onPreview,
          ),
          const Spacer(),
          _FloatAction(
            key: const Key('editor-reset'),
            icon: Icons.restart_alt_rounded,
            tooltip: 'Reset the edits',
            onTap: canReset ? onReset : null,
          ),
          const SizedBox(width: 8),
          _FloatAction(
            key: const Key('editor-share'),
            icon: Icons.share_rounded,
            tooltip: 'Share the frame',
            onTap: onShare,
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: saveLabel,
            child: Tooltip(
              message: saveLabel,
              child: Pressable(
                child: GestureDetector(
                  key: const Key('editor-save'),
                  onTap: saving ? null : onSave,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: palette.ink,
                      shape: const StadiumBorder(),
                    ),
                    child: saving
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.4,
                              valueColor: AlwaysStoppedAnimation(palette.paper),
                            ),
                          )
                        : Icon(
                            Icons.download_rounded,
                            size: 20,
                            color: palette.paper,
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

/// One floating action: a soft circle on the page, with no border.
class _FloatAction extends StatelessWidget {
  const _FloatAction({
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
              duration: const Duration(milliseconds: 120),
              opacity: onTap == null ? 0.35 : 1,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: palette.soft,
                  shape: const StadiumBorder(),
                ),
                child: Icon(icon, size: 19, color: palette.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
