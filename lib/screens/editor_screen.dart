import 'dart:async';
import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../models/photo_exif.dart';
import '../services/frame_exporter.dart';
import '../services/photo_importer.dart';
import '../services/photo_session.dart';
import '../services/temp_storage.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_frame_preview.dart';
import '../widgets/app_route.dart';
import '../widgets/editor_workbench.dart';
import '../widgets/frame_preview.dart';
import '../widgets/full_frame_view.dart';
import '../widgets/metadata_table.dart';
import '../widgets/page_scroll.dart';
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

  FrameTemplate _template = paperTemplate;
  CaptionAlignment? _alignment;
  FramePaper? _paper;
  double? _aspect;

  /// The photos of the second, third and fourth slots of a multi-photo
  /// template. The photo the editor opened with is always the first slot.
  final List<PhotoSession> _extras = [];
  int _pickingSlot = -1;

  List<ui.Image> get _extraPhotos => [
    for (final session in _extras) session.preview,
  ];

  int get _filledSlots => _session == null ? 0 : 1 + _extras.length;

  FrameCaption get _caption => FrameCaption.fromExif(_exif ?? PhotoExif.empty);

  /// The paper in use: the user's choice, or the template's own default.
  FramePaper? get _effectivePaper => _paper ?? _template.defaultPaper;

  String get _aspectLabel => switch (_aspect) {
    null => 'Auto',
    1.0 => '1:1',
    0.8 => '4:5',
    1.5 => '3:2',
    0.5625 => '9:16',
    _ => 'Custom',
  };

  /// The shape of the frame on screen. The workbench gives the preview pane
  /// exactly this height, so the pane ends where the art ends.
  double? get _frameAspect {
    final aspect = _aspect;
    if (aspect != null) return aspect;
    final session = _session;
    if (session == null) return null;
    return FrameComposition.aspectFor(
      template: _template,
      caption: _caption,
      photo: session.preview,
      extraPhotos: _extraPhotos,
      alignment: _alignment,
      paper: _paper,
    );
  }

  String get _paperLabel {
    final paper = _effectivePaper;
    if (paper?.blur == true) return 'Blur';
    if (_paper == null) return 'Template';
    if (paper?.color?.toARGB32() == _template.paper.toARGB32()) {
      return 'Template';
    }
    return 'Custom';
  }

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
    for (final session in _extras) {
      session.dispose();
      unawaited(TempStorage.releasePickedFile(session.path));
    }
    _session?.dispose();
    // The picker keeps its own copy in the app cache. The editor is done with
    // it, so remove it now instead of leaving tens of megabytes on the phone.
    unawaited(TempStorage.releasePickedFile(widget.photoPath));
    super.dispose();
  }

  /// Fills one slot of a multi-photo template. Tapping a filled slot replaces
  /// its photo; the first slot is always the photo the editor opened with.
  Future<void> _pickExtra(int index) async {
    if (_pickingSlot >= 0) return;
    setState(() => _pickingSlot = index);
    try {
      final path = await const PhotoImporter().pickFromGallery();
      if (path == null) return;
      final session = await widget.loader.load(path);
      if (!mounted) {
        session.dispose();
        unawaited(TempStorage.releasePickedFile(path));
        return;
      }
      final previous = index - 1 < _extras.length ? _extras[index - 1] : null;
      setState(() {
        if (index - 1 < _extras.length) {
          _extras[index - 1] = session;
        } else {
          _extras.add(session);
        }
      });
      if (previous != null) {
        previous.dispose();
        unawaited(TempStorage.releasePickedFile(previous.path));
      }
    } on Object catch (error) {
      _showMessage('That photo could not be added. $error');
    } finally {
      if (mounted) setState(() => _pickingSlot = -1);
    }
  }

  void _removeExtra(int index) {
    if (index >= _extras.length) return;
    final session = _extras.removeAt(index);
    session.dispose();
    unawaited(TempStorage.releasePickedFile(session.path));
    setState(() {});
  }

  Future<void> _openAspect() async {
    final session = _session;
    if (session == null) return;
    final result = await Navigator.of(context).push<AspectRatioResult>(
      appRoute(
        (context) => AspectRatioScreen(
          photo: session.preview,
          extraPhotos: _extraPhotos,
          caption: _caption,
          template: _template,
          aspect: _aspect,
          alignment: _alignment,
          paper: _paper,
          blurPhoto: session.blurPhoto,
        ),
      ),
    );
    if (result != null && mounted) setState(() => _aspect = result.aspect);
  }

  Future<void> _openColor() async {
    final session = _session;
    if (session == null) return;
    final result = await Navigator.of(context).push<FrameColorResult>(
      appRoute(
        (context) => FrameColorScreen(
          photo: session.preview,
          extraPhotos: _extraPhotos,
          caption: _caption,
          template: _template,
          alignment: _alignment,
          paper: _effectivePaper,
          aspect: _aspect,
          blurPhoto: session.blurPhoto,
        ),
      ),
    );
    if (result != null && mounted) setState(() => _paper = result.paper);
  }

  Future<void> _openDetails() async {
    final exif = _exif;
    final original = _originalExif;
    if (exif == null || original == null) return;
    final result = await Navigator.of(context).push<PhotoExif>(
      appRoute((context) => MetadataEditScreen(exif: exif, original: original)),
    );
    if (result != null && mounted) setState(() => _exif = result);
  }

  Future<void> _export() async {
    final session = _session;
    if (session == null || _exporting) return;
    final missing = _template.slotCount - _filledSlots;
    if (missing > 0) {
      _showMessage(
        'This template needs ${_template.slotCount} photos. '
        'Add $missing more first.',
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final result = await const FrameExporter().export(
        photoPath: session.path,
        extraPhotoPaths: [for (final extra in _extras) extra.path],
        template: _template,
        caption: _caption,
        alignment: _alignment,
        paper: _paper,
        aspect: _aspect,
      );
      await Gal.putImageBytes(
        result.bytes,
        name:
            'frames_${DateTime.now().millisecondsSinceEpoch}.${result.format.extension}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Saved to Photos · ${result.format.label} '
              '${result.pixelLabel} · ${result.sizeLabel}',
            ),
            action: SnackBarAction(label: 'OPEN', onPressed: () => Gal.open()),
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
              eyebrow: 'Template',
              title: _template.name,
              trailing: PrimaryButton(
                label: 'Export',
                onPressed: _session == null ? null : _export,
                busy: _exporting,
                compact: true,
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
    final preview = AnimatedFramePreview(
      photo: session.preview,
      extraPhotos: _extraPhotos,
      blurPhoto: session.blurPhoto,
      caption: _caption,
      template: _template,
      alignment: _alignment,
      paper: _paper,
      aspect: _aspect,
    );

    final controls = PageScroll(
      key: const Key('editor-controls'),
      maxWidth: 620,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
      children: [
        _EditorToolbar(
          aspect: _aspectLabel,
          paper: _paperLabel,
          paperSwatch: _effectivePaper?.blur == true
              ? null
              : (_effectivePaper?.color ?? _template.paper),
          paperBlur: _effectivePaper?.blur == true,
          details: exif.hasMetadata ? '${exif.tagCount} tags' : 'No EXIF',
          onAspect: _openAspect,
          onColour: _openColor,
          onDetails: _openDetails,
        ),
        const SizedBox(height: 22),
        _TemplateStrip(
          photo: session.preview,
          blurPhoto: session.blurPhoto,
          caption: _caption,
          alignment: _alignment,
          paper: _paper,
          aspect: _aspect,
          selected: _template.id,
          extraPhotos: _extraPhotos,
          onSelected: (template) => setState(() => _template = template),
        ),
        if (_template.slotCount > 1) ...[
          const SizedBox(height: 22),
          SectionHeader(
            label: 'Photos',
            trailing: '$_filledSlots / ${_template.slotCount}',
          ),
          const SizedBox(height: 10),
          _PhotoSlots(
            photos: [session.preview, ..._extraPhotos],
            slotCount: _template.slotCount,
            busySlot: _pickingSlot,
            allowsRemove: _template.slotCount > 1,
            onPick: _pickExtra,
            onRemove: _removeExtra,
          ),
        ],
        if (_template.usesCaptionAlignment) ...[
          const SizedBox(height: 24),
          SectionHeader(label: 'Caption position'),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final option in CaptionAlignment.values) ...[
                if (option != CaptionAlignment.left) const SizedBox(width: 8),
                Expanded(
                  child: _AlignmentOption(
                    alignment: option,
                    selected:
                        (_alignment ?? _template.captionAlignment) == option,
                    onTap: () => setState(() => _alignment = option),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 26),
        SectionHeader(
          label: 'From the file',
          trailing: exif.hasMetadata
              ? '${exif.tagCount} tags read'
              : 'none found',
        ),
        MetadataTable(exif: exif),
        if (!exif.hasMetadata) ...[
          const SizedBox(height: 12),
          Text(
            'This file has no EXIF block. Some apps and chat apps remove it '
            'when they send a photo. Try the original file from the camera.',
            style: AppText.note.copyWith(color: palette.inkSoft),
          ),
        ],
      ],
    );

    return EditorWorkbench(
      previewKey: const Key('editor-preview'),
      previewAspect: _frameAspect,
      preview: preview,
      fullPreview: FullFrameScreen(
        photo: session.preview,
        extraPhotos: _extraPhotos,
        blurPhoto: session.blurPhoto,
        caption: _caption,
        template: _template,
        alignment: _alignment,
        paper: _paper,
        aspect: _aspect,
      ),
      controls: controls,
    );
  }

  Widget _centred({
    required String title,
    required String body,
    required Widget action,
  }) {
    final palette = context.palette;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.title.copyWith(color: palette.ink)),
              const SizedBox(height: 10),
              Text(
                body,
                style: AppText.note.copyWith(color: palette.inkSoft),
              ),
              const SizedBox(height: 20),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

/// The slots of a multi-photo template, in one row and in reading order. A
/// filled slot keeps the photo; an empty slot asks for one.
class _PhotoSlots extends StatelessWidget {
  const _PhotoSlots({
    required this.photos,
    required this.slotCount,
    required this.busySlot,
    required this.allowsRemove,
    required this.onPick,
    required this.onRemove,
  });

  final List<ui.Image> photos;
  final int slotCount;
  final int busySlot;
  final bool allowsRemove;
  final ValueChanged<int> onPick;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final size = (constraints.maxWidth - gap * (slotCount - 1)) / slotCount;
        return Row(
          children: [
            for (var index = 0; index < slotCount; index++) ...[
              if (index > 0) const SizedBox(width: gap),
              SizedBox(
                width: size,
                height: size,
                child: _PhotoSlot(
                  index: index,
                  image: index < photos.length ? photos[index] : null,
                  busy: busySlot == index,
                  canRemove:
                      allowsRemove && index > 0 && index < photos.length,
                  onTap: () => onPick(index),
                  onRemove: () => onRemove(index),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.index,
    required this.image,
    required this.busy,
    required this.canRemove,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final ui.Image? image;
  final bool busy;
  final bool canRemove;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final photo = image;
    return Semantics(
      button: true,
      label: photo == null ? 'Add photo ${index + 1}' : 'Photo ${index + 1}',
      child: Pressable(
        child: GestureDetector(
          onTap: busy ? null : onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(corners.tile),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: palette.soft,
                    shape: corners.shape(
                      corners.tile,
                      BorderSide(
                        color: palette.ink.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  child: photo == null
                      ? Center(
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
                        )
                      : RawImage(image: photo, fit: BoxFit.cover),
                ),
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    width: 15,
                    height: 15,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0x8A000000),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: AppText.micro.copyWith(
                        color: const Color(0xFFF7F2E8),
                        fontSize: 8,
                        height: 1,
                      ),
                    ),
                  ),
                ),
                if (canRemove)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Semantics(
                      button: true,
                      label: 'Remove photo ${index + 1}',
                      child: GestureDetector(
                        onTap: onRemove,
                        child: Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          color: Colors.transparent,
                          child: Container(
                            width: 15,
                            height: 15,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Color(0x8A000000),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 10,
                              color: Color(0xFFF7F2E8),
                            ),
                          ),
                        ),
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

/// Three quiet tiles under the preview. The value under each label says what
/// is active now, so the editor does not need a second status block.
class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.aspect,
    required this.paper,
    required this.paperSwatch,
    required this.paperBlur,
    required this.details,
    required this.onAspect,
    required this.onColour,
    required this.onDetails,
  });

  final String aspect;
  final String paper;
  final Color? paperSwatch;
  final bool paperBlur;
  final String details;
  final VoidCallback onAspect;
  final VoidCallback onColour;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Tool(
            icon: Icons.aspect_ratio,
            label: 'Aspect',
            value: aspect,
            onTap: onAspect,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Tool(
            icon: Icons.palette_outlined,
            label: 'Colour',
            value: paper,
            swatch: paperSwatch,
            blur: paperBlur,
            onTap: onColour,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Tool(
            icon: Icons.edit_outlined,
            label: 'Details',
            value: details,
            onTap: onDetails,
          ),
        ),
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.swatch,
    this.blur = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Color? swatch;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: Pressable(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: corners.shape(corners.tile),
            child: Container(
              height: 78,
              decoration: ShapeDecoration(
                color: palette.soft,
                shape: corners.shape(corners.tile),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (swatch != null)
                    Container(
                      width: 16,
                      height: 16,
                      decoration: ShapeDecoration(
                        color: swatch,
                        shape: corners.shape(
                          5,
                          BorderSide(
                            color: palette.ink.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(
                      blur ? Icons.blur_on : icon,
                      size: 17,
                      color: palette.ink,
                    ),
                  const SizedBox(height: 8),
                  Text(
                    label.toUpperCase(),
                    style: AppText.micro.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.weight(AppText.value, 500).copyWith(
                        color: palette.ink,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
    this.extraPhotos = const [],
    this.blurPhoto,
    required this.selected,
    required this.onTap,
    this.alignment,
    this.paper,
    this.aspect,
  });

  final FrameTemplate template;
  final ui.Image photo;
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final double? aspect;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final tile = corners.within(corners.tile, 3);
    return Semantics(
      button: true,
      selected: selected,
      label: '${template.name} template',
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 104,
            child: Column(
              children: [
                SizedBox(
                  height: 104,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.all(3),
                    decoration: ShapeDecoration(
                      shape: corners.shape(
                        tile,
                        BorderSide(
                          color: selected ? palette.ink : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: palette.soft,
                        shape: corners.shape(tile),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Center(
                          child: FramePreview(
                            photo: photo,
                            extraPhotos: extraPhotos,
                            blurPhoto: blurPhoto,
                            caption: caption,
                            template: template,
                            alignment: alignment,
                            paper: paper,
                            aspect: aspect,
                            shadow: false,
                            cacheRaster: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: AppText.weight(
                    AppText.micro,
                    selected ? 700 : 500,
                  ).copyWith(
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

/// The template cards in one row, with arrows that step the row and a counter
/// that says where the row is.
class _TemplateStrip extends StatefulWidget {
  const _TemplateStrip({
    required this.photo,
    required this.caption,
    this.extraPhotos = const [],
    this.blurPhoto,
    required this.selected,
    required this.onSelected,
    this.alignment,
    this.paper,
    this.aspect,
  });

  final ui.Image photo;
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final String selected;
  final ValueChanged<FrameTemplate> onSelected;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final double? aspect;

  @override
  State<_TemplateStrip> createState() => _TemplateStripState();
}

class _TemplateStripState extends State<_TemplateStrip> {
  static const _card = 104.0;
  static const _gap = 10.0;
  static const _step = _card + _gap;

  final ScrollController _controller = ScrollController();
  bool _back = false;
  bool _forward = true;
  int _index = 0;

  /// The card the editor is using. The counter follows the pick, not the
  /// row, so it stays true when the row is scrolled anywhere.
  int get _selectedIndex {
    final index = frameTemplates.indexWhere((t) => t.id == widget.selected);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _controller.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    final back = position.pixels > 2;
    final forward = position.pixels < position.maxScrollExtent - 2;
    final index = (position.pixels / _step).round().clamp(
      0,
      frameTemplates.length - 1,
    );
    if (back == _back && forward == _forward && index == _index) return;
    setState(() {
      _back = back;
      _forward = forward;
      _index = index;
    });
  }

  void _stepBy(double direction) {
    if (!_controller.hasClients) return;
    final target = (_controller.offset + direction * _step).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _reveal(int index) {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final target = (index * _step - (position.viewportDimension - _card) / 2)
        .clamp(0.0, position.maxScrollExtent);
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'TEMPLATE',
              style: AppText.label.copyWith(color: palette.inkSoft),
            ),
            const Spacer(),
            Text(
              '${_selectedIndex + 1} / ${frameTemplates.length}',
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
            const SizedBox(width: 10),
            _StripArrow(
              icon: Icons.chevron_left,
              tooltip: 'Previous template',
              onPressed: _back ? () => _stepBy(-1) : null,
            ),
            const SizedBox(width: 4),
            _StripArrow(
              icon: Icons.chevron_right,
              tooltip: 'Next template',
              onPressed: _forward ? () => _stepBy(1) : null,
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 126,
          child: ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.92, 1],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: ListView.separated(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              itemCount: frameTemplates.length,
              separatorBuilder: (_, _) => const SizedBox(width: _gap),
              itemBuilder: (context, index) {
                final template = frameTemplates[index];
                return _TemplateCard(
                  template: template,
                  photo: widget.photo,
                  extraPhotos: widget.extraPhotos,
                  blurPhoto: widget.blurPhoto,
                  caption: widget.caption,
                  alignment: widget.alignment,
                  paper: widget.paper,
                  aspect: widget.aspect,
                  selected: template.id == widget.selected,
                  onTap: () {
                    widget.onSelected(template);
                    _reveal(index);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// One arrow of the template strip. A dim arrow does nothing at the ends.
class _StripArrow extends StatelessWidget {
  const _StripArrow({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: Pressable(
          child: GestureDetector(
            onTap: onPressed,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: enabled ? 1 : 0.3,
              child: SizedBox(
                width: 30,
                height: 30,
                child: Icon(icon, size: 19, color: palette.ink),
              ),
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
            height: 44,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? palette.ink : palette.soft,
              shape: const StadiumBorder(),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }
}
