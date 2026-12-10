import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_template.dart';
import '../frames/photo_crop.dart';
import '../frames/templates.dart';
import '../models/photo_exif.dart';
import '../services/frame_exporter.dart';
import '../services/photo_session.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/app_route.dart';
import '../widgets/frame_crop_surface.dart';
import '../widgets/frame_preview.dart';
import '../widgets/metadata_table.dart';
import '../widgets/pressable.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';
import 'aspect_ratio_screen.dart';
import 'frame_color_screen.dart';
import 'metadata_edit_screen.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.photoPath,
    this.loader = const PhotoSessionLoader(),
  });

  final String photoPath;

  /// Loads the photo. Replaced in render tests with a preloaded session.
  final PhotoSessionLoader loader;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  PhotoSession? _session;
  PhotoExif? _exif;
  PhotoExif? _originalExif;
  String? _error;
  bool _exporting = false;
  bool _frameGesture = false;
  ExportResult? _lastExport;

  FrameTemplate _template = paperTemplate;
  CaptionAlignment? _alignment;
  Color? _paper;
  PhotoCrop _crop = PhotoCrop.original;

  FrameCaption get _caption => FrameCaption.fromExif(_exif ?? PhotoExif.empty);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final session = await widget.loader.load(widget.photoPath);
      if (!mounted) {
        session.dispose();
        return;
      }
      setState(() {
        _session = session;
        _exif = session.exif;
        _originalExif = session.exif;
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = 'This photo could not be opened.\n$error');
      }
    }
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  Future<void> _openAspectRatio() async {
    final session = _session;
    if (session == null) return;
    final result = await Navigator.of(context).push<PhotoCrop>(
      appRoute(
        (context) => AspectRatioScreen(
          photo: session.preview,
          caption: _caption,
          template: _template,
          crop: _crop,
          alignment: _alignment,
          paper: _paper,
        ),
      ),
    );
    if (result != null && mounted) setState(() => _crop = result);
  }

  Future<void> _openColor() async {
    final session = _session;
    if (session == null) return;
    final result = await Navigator.of(context).push<FrameColorResult>(
      appRoute(
        (context) => FrameColorScreen(
          photo: session.preview,
          caption: _caption,
          template: _template,
          crop: _crop,
          alignment: _alignment,
          paper: _paper,
        ),
      ),
    );
    if (result != null && mounted) setState(() => _paper = result.color);
  }

  Future<void> _openDetails() async {
    final exif = _exif;
    final original = _originalExif;
    if (exif == null || original == null) return;
    final result = await Navigator.of(context).push<PhotoExif>(
      appRoute(
        (context) => MetadataEditScreen(exif: exif, original: original),
      ),
    );
    if (result != null && mounted) setState(() => _exif = result);
  }

  Future<void> _export() async {
    final session = _session;
    if (session == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final result = await const FrameExporter().export(
        photoPath: session.path,
        template: _template,
        caption: _caption,
        crop: _crop,
        alignment: _alignment,
        paper: _paper,
      );
      await Gal.putImageBytes(
        result.bytes,
        name:
            'frames_${DateTime.now().millisecondsSinceEpoch}.${result.format.extension}',
      );
      if (!mounted) return;
      setState(() => _lastExport = result);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Saved to Photos · ${result.format.label} ${result.pixelLabel}',
            ),
            action: SnackBarAction(
              label: 'OPEN',
              onPressed: () => Gal.open(),
            ),
          ),
        );
    } on GalException catch (error) {
      _showMessage(
        error.type == GalExceptionType.permissionDenied
            ? 'Frames needs permission to add photos. Allow it in Settings, then try again.'
            : 'The photo could not be saved. ${error.type.name}',
      );
    } on Object catch (error) {
      _showMessage('The frame could not be rendered. $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              title: _template.name,
              trailing: TextAction(
                label: 'Export',
                onPressed: _session == null ? null : _export,
                busy: _exporting,
              ),
            ),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final error = _error;
    if (error != null) {
      return _centred(
        title: 'No frame yet',
        body: error,
        action: TextAction(
          label: 'Choose another photo',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final session = _session;
    if (session == null) {
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.4),
        ),
      );
    }

    final exif = _exif ?? PhotoExif.empty;
    final palette = context.palette;
    return SingleChildScrollView(
      physics: _frameGesture ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: FrameCropSurface(
              key: ValueKey(_template.id),
              photo: session.preview,
              caption: _caption,
              template: _template,
              crop: _crop,
              alignment: _alignment,
              paper: _paper,
              onGestureChanged: (active) =>
                  setState(() => _frameGesture = active),
              onCropChanged: (crop) => setState(() => _crop = crop),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'TAP THE PHOTO · DRAG TO MOVE · PINCH TO ZOOM · '
              'PULL A CORNER FOR THE BORDER',
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(
                color: palette.inkSoft,
                fontSize: 9,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ActionTile(
                  icon: Icons.aspect_ratio,
                  label: 'Aspect',
                  onPressed: _openAspectRatio,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ActionTile(
                  icon: Icons.palette_outlined,
                  label: 'Colour',
                  swatch: _paper ?? _template.paper,
                  onPressed: _openColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ActionTile(
                  icon: Icons.edit_outlined,
                  label: 'Details',
                  onPressed: _openDetails,
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          SectionHeader(label: 'Template'),
          const SizedBox(height: 12),
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: frameTemplates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final template = frameTemplates[index];
                return _TemplateCard(
                  template: template,
                  photo: session.preview,
                  caption: _caption,
                  crop: _crop,
                  alignment: _alignment,
                  paper: _paper,
                  selected: template.id == _template.id,
                  onTap: () => setState(() => _template = template),
                );
              },
            ),
          ),
          const SizedBox(height: 30),
          SectionHeader(label: 'Caption position'),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final option in CaptionAlignment.values) ...[
                if (option != CaptionAlignment.left) const SizedBox(width: 8),
                Expanded(
                  child: _AlignmentOption(
                    alignment: option,
                    selected: (_alignment ?? _template.captionAlignment) ==
                        option,
                    onTap: () => setState(() => _alignment = option),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 30),
          SectionHeader(
            label: 'Metadata',
            trailing: exif.hasMetadata
                ? '${exif.tagCount} tags read'
                : 'none found',
          ),
          MetadataTable(exif: exif),
          if (!exif.hasMetadata) ...[
            const SizedBox(height: 14),
            Text(
              'This file has no EXIF block. Some apps and chat apps remove it '
              'when they send a photo. Try the original file from the camera.',
              style: AppText.body.copyWith(color: palette.inkSoft),
            ),
          ],
          const SizedBox(height: 28),
          Center(
            child: Text(
              _lastExport == null
                  ? '${session.format.label} · FULL RESOLUTION'
                  : 'LAST SAVE · ${_lastExport!.format.label} '
                        '${_lastExport!.pixelLabel}',
              style: AppText.label.copyWith(color: palette.inkSoft),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _centred({
    required String title,
    required String body,
    required Widget action,
  }) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title.copyWith(color: palette.ink)),
          const SizedBox(height: 12),
          Text(body, style: AppText.body.copyWith(color: palette.inkSoft)),
          const SizedBox(height: 20),
          action,
        ],
      ),
    );
  }
}

/// A mini frame with the user's own photo, so the template choice is a picture
/// and not a word.
class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.photo,
    required this.caption,
    required this.crop,
    required this.selected,
    required this.onTap,
    this.alignment,
    this.paper,
  });

  final FrameTemplate template;
  final ui.Image photo;
  final FrameCaption caption;
  final PhotoCrop crop;
  final CaptionAlignment? alignment;
  final Color? paper;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${template.name} template',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 116,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FramePreview(
                      photo: photo,
                      caption: caption,
                      template: template,
                      crop: crop,
                      alignment: alignment,
                      paper: paper,
                      shadow: false,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  height: 2,
                  width: selected ? 34 : 0,
                  color: palette.ink,
                ),
                const SizedBox(height: 7),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: AppText.label.copyWith(
                    color: selected ? palette.ink : palette.inkSoft,
                  ),
                  child: Text(template.name.toUpperCase()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlignmentOption extends StatelessWidget {
  const _AlignmentOption({
    required this.alignment,
    required this.selected,
    required this.onTap,
  });

  final CaptionAlignment alignment;
  final bool selected;
  final VoidCallback onTap;

  String get _label => switch (alignment) {
    CaptionAlignment.left => 'Left',
    CaptionAlignment.center => 'Centre',
    CaptionAlignment.right => 'Right',
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '$_label caption position',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? palette.ink : Colors.transparent,
              border: Border.all(
                color: selected ? palette.ink : palette.hairline,
              ),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  switch (alignment) {
                    CaptionAlignment.left => Icons.format_align_left,
                    CaptionAlignment.center => Icons.format_align_center,
                    CaptionAlignment.right => Icons.format_align_right,
                  },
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
                  child: Text(_label.toUpperCase()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
