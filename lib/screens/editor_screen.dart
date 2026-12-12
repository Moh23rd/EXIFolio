import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../models/photo_exif.dart';
import '../services/blur_backdrop.dart';
import '../services/frame_exporter.dart';
import '../services/photo_importer.dart';
import '../services/photo_session.dart';
import '../services/temp_storage.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_frame_preview.dart';
import '../widgets/app_route.dart';
import '../widgets/editor_panels.dart';
import '../widgets/full_frame_view.dart';
import '../widgets/primary_button.dart';
import '../widgets/scroll_fade.dart';
import 'aspect_ratio_screen.dart';
import 'editor_text_sheet.dart';
import 'metadata_edit_screen.dart';

/// The one screen where a frame is made.
///
/// The frame, the photos and the controls each have a fixed place: the frame
/// never moves, the four panels take turns under it, and every action sits in
/// the bottom bar. A batch of photos shares one set of edits; each photo only
/// keeps its own text from the file.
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

/// One change the editor can take back.
class _Snapshot {
  const _Snapshot({
    required this.template,
    required this.text,
    required this.signature,
    required this.textBox,
    required this.look,
    required this.paper,
    required this.aspect,
    required this.alignment,
  });

  final FrameTemplate template;
  final FrameText text;
  final String? signature;
  final String? textBox;
  final FrameLook look;
  final FramePaper? paper;
  final double? aspect;
  final CaptionAlignment? alignment;
}

/// One frame to render: a photo and the photos that fill the other slots.
class _FrameJob {
  const _FrameJob(this.photo, this.extras);

  final PhotoSession photo;
  final List<PhotoSession> extras;
}

class _EditorScreenState extends State<EditorScreen> {
  final List<PhotoSession> _batch = [];
  int _index = 0;

  /// The EXIF in use for each photo. Editing the details changes one photo.
  final Map<String, PhotoExif> _exif = {};
  final Map<String, PhotoExif> _originalExif = {};

  /// Files this screen copied out of the picker, so they can be cleaned up.
  final Set<String> _picked = {};

  String? _error;
  bool _exporting = false;
  bool _picking = false;

  FrameTemplate _template = paperTemplate;
  FrameText _text = const FrameText();
  String? _signature;
  String? _textBox;
  FrameLook _look = FrameLook.none;
  FramePaper? _paper;
  double? _aspect;
  CaptionAlignment? _alignment;

  final List<_Snapshot> _history = [];

  /// The state before a colour drag, kept whole so undo takes back one drag.
  _Snapshot? _paperEdit;

  /// Drives the change checks of the blur paper. A strength the user picked
  /// makes one new soft copy per photo; the copy from open is used at the
  /// default strength, so the common case costs no extra memory.
  final Map<String, ui.Image> _blurCopies = {};
  final Map<String, double> _blurCopyStrength = {};
  int _blurJob = 0;

  EditorTab _tab = EditorTab.templates;

  PhotoSession? get _current =>
      _batch.isEmpty ? null : _batch[_index.clamp(0, _batch.length - 1)];

  PhotoExif _exifFor(PhotoSession session) =>
      _exif[session.path] ?? session.exif;

  /// The blurred paper for a photo at the chosen intensity.
  ui.Image? _blurFor(PhotoSession session) =>
      _blurCopies[session.path] ?? session.blurPhoto;

  /// The paper these edits paint: the chosen one, or the design default.
  FramePaper? get _effectivePaper => _paper ?? _template.defaultPaper;

  double get _blurStrength => _effectivePaper?.blur == true
      ? _effectivePaper!.strength
      : FramePaper.defaultBlurStrength;

  FrameCaption _baseCaption(PhotoSession session) =>
      FrameCaption.fromExif(_exifFor(session));

  /// The caption of one photo: the file text under the user's text, plus the
  /// signature and the text box the user set for the whole batch.
  FrameCaption _captionFor(PhotoSession session) =>
      _baseCaption(session)
          .withText(_text)
          .withNotes(signature: _signature, textBox: _textBox);

  List<ui.Image> get _extraPhotos => [
    for (final session in _batch.skip(1).take(3)) session.preview,
  ];

  bool get _isCustom =>
      !_look.isEmpty ||
      !_text.isEmpty ||
      _signature != null ||
      _textBox != null ||
      _paper != null ||
      _aspect != null ||
      _alignment != null;

  String get _aspectLabel => switch (_aspect) {
    null => 'Auto',
    1.0 => '1:1',
    0.8 => '4:5',
    1.5 => '3:2',
    0.5625 => '9:16',
    _ => 'Custom',
  };

  String get _detailsLabel {
    final session = _current;
    if (session == null) return '—';
    final exif = _exifFor(session);
    return exif.hasMetadata ? '${exif.tagCount} tags' : 'No EXIF';
  }

  /// The shape of the frame on screen. The preview takes exactly this shape, so
  /// no blank band sits under the art.
  double? get _frameAspect {
    final aspect = _aspect;
    if (aspect != null) return aspect;
    final session = _current;
    if (session == null) return null;
    return FrameComposition.aspectFor(
      template: _template,
      caption: _captionFor(session),
      photo: session.preview,
      extraPhotos: _extraPhotos,
      alignment: _alignment,
      paper: _paper,
      look: _look,
    );
  }

  CaptionPlacement get _placement =>
      _look.placement ?? _template.captionPlacement;

  bool get _placementEditable =>
      _template.layout == FrameLayout.standard && !_template.splitCaption;

  bool get _markEditable => _template.layout == FrameLayout.standard;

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
        _batch.add(session);
        _picked.add(widget.photoPath);
        _picked.add(session.path);
        _exif[session.path] = session.exif;
        _originalExif[session.path] = session.exif;
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = 'This photo could not be opened.\n$error');
      }
    }
  }

  @override
  void dispose() {
    for (final image in _blurCopies.values) {
      image.dispose();
    }
    for (final session in _batch) {
      session.dispose();
    }
    for (final path in _picked) {
      unawaited(TempStorage.releasePickedFile(path));
    }
    super.dispose();
  }

  _Snapshot _snapshot() => _Snapshot(
    template: _template,
    text: _text,
    signature: _signature,
    textBox: _textBox,
    look: _look,
    paper: _paper,
    aspect: _aspect,
    alignment: _alignment,
  );

  /// Puts a copy of the state on the undo stack, then changes it.
  void _commit(VoidCallback change) {
    final snapshot = _snapshot();
    setState(() {
      _history.add(snapshot);
      change();
    });
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final snapshot = _history.removeLast();
      _template = snapshot.template;
      _text = snapshot.text;
      _signature = snapshot.signature;
      _textBox = snapshot.textBox;
      _look = snapshot.look;
      _paper = snapshot.paper;
      _aspect = snapshot.aspect;
      _alignment = snapshot.alignment;
    });
    unawaited(_refreshBlur());
  }

  void _reset() {
    if (!_isCustom) return;
    _commit(() {
      _text = const FrameText();
      _signature = null;
      _textBox = null;
      _look = FrameLook.none;
      _paper = null;
      _aspect = null;
      _alignment = null;
    });
    unawaited(_refreshBlur());
  }

  /// Adds a photo to the batch. The edits already made apply to it too.
  Future<void> _addPhoto() async {
    if (_picking) return;
    if (_batch.length >= EditorFilmstrip.maxPhotos) {
      _showMessage(
        'A batch holds up to ${EditorFilmstrip.maxPhotos} photos. '
        'Save these first.',
      );
      return;
    }
    setState(() => _picking = true);
    String? path;
    try {
      path = await const PhotoImporter().pickFromGallery();
      if (path == null) return;
      final session = await widget.loader.load(path);
      if (!mounted) {
        session.dispose();
        unawaited(TempStorage.releasePickedFile(path));
        return;
      }
      setState(() {
        _batch.add(session);
        _picked.add(path!);
        _picked.add(session.path);
        _exif[session.path] = session.exif;
        _originalExif[session.path] = session.exif;
        _index = _batch.length - 1;
      });
      unawaited(_refreshBlur());
    } on Object catch (error) {
      _showMessage('That photo could not be added. $error');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removePhoto(int index) {
    if (index <= 0 || index >= _batch.length) return;
    final session = _batch.removeAt(index);
    final copy = _blurCopies.remove(session.path);
    _blurCopyStrength.remove(session.path);
    if (copy != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => copy.dispose());
    }
    session.dispose();
    _exif.remove(session.path);
    _originalExif.remove(session.path);
    if (mounted) {
      setState(() => _index = _index.clamp(0, _batch.length - 1));
    }
    unawaited(TempStorage.releasePickedFile(session.path));
  }

  Future<void> _openText(EditorTextField field) async {
    final session = _current;
    if (session == null) return;
    final base = _baseCaption(session);
    final (value, fromFile) = switch (field) {
      EditorTextField.headline => (_text.headline, base.headline ?? ''),
      EditorTextField.details => (_text.details, base.details),
      EditorTextField.date => (_text.date, base.dateLine ?? ''),
      EditorTextField.signature => (_signature, ''),
      EditorTextField.textBox => (_textBox, ''),
    };
    final result = await showEditorTextSheet(
      context,
      field: field,
      value: value,
      fromFile: fromFile,
    );
    if (result == null || !mounted) return;
    _commit(() {
      switch (field) {
        case EditorTextField.headline:
          _text = _text.copyWith(headline: result);
        case EditorTextField.details:
          _text = _text.copyWith(details: result);
        case EditorTextField.date:
          _text = _text.copyWith(date: result);
        case EditorTextField.signature:
          _signature = result.trim().isEmpty ? null : result;
        case EditorTextField.textBox:
          _textBox = result.trim().isEmpty ? null : result;
      }
    });
  }

  Future<void> _openAspect() async {
    final session = _current;
    if (session == null) return;
    final result = await Navigator.of(context).push<AspectRatioResult>(
      appRoute(
        (context) => AspectRatioScreen(
          photo: session.preview,
          extraPhotos: _extraPhotos,
          blurPhoto: _blurFor(session),
          caption: _captionFor(session),
          template: _template,
          aspect: _aspect,
          alignment: _alignment,
          paper: _paper,
          look: _look,
        ),
      ),
    );
    if (result != null && mounted) {
      _commit(() => _aspect = result.aspect);
    }
  }

  Future<void> _openDetails() async {
    final session = _current;
    if (session == null) return;
    final exif = _exifFor(session);
    final original = _originalExif[session.path] ?? exif;
    final result = await Navigator.of(context).push<PhotoExif>(
      appRoute((context) => MetadataEditScreen(exif: exif, original: original)),
    );
    if (result != null && mounted) {
      setState(() => _exif[session.path] = result);
    }
  }

  void _selectTemplate(FrameTemplate template) {
    if (template.id == _template.id) return;
    _commit(() {
      _template = template;
      _alignment = null;
      _look = _look.copyWith(clearPlacement: true);
    });
    unawaited(_refreshBlur());
  }

  void _beginPaperEdit() => _paperEdit = _snapshot();

  void _endPaperEdit() {
    final start = _paperEdit;
    _paperEdit = null;
    if (start == null || start.paper == _paper) return;
    setState(() => _history.add(start));
    unawaited(_refreshBlur());
  }

  void _previewPaper(FramePaper? paper) => setState(() => _paper = paper);

  /// Makes the soft paper at the chosen blur strength. Photos at that strength
  /// are skipped, and a return to the default drops the extra copies.
  Future<void> _refreshBlur() async {
    final run = ++_blurJob;
    final strength = _blurStrength;
    const defaultStrength = FramePaper.defaultBlurStrength;

    if ((strength - defaultStrength).abs() < 0.005) {
      if (_blurCopies.isEmpty) return;
      final retired = _blurCopies.values.toList();
      setState(() {
        _blurCopies.clear();
        _blurCopyStrength.clear();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final image in retired) {
          image.dispose();
        }
      });
      return;
    }

    for (final session in List<PhotoSession>.of(_batch)) {
      if ((_blurCopyStrength[session.path] ?? defaultStrength) == strength) {
        continue;
      }
      _blurCopyStrength[session.path] = strength;
      final ui.Image image;
      try {
        image = await makeBlurBackdrop(session.preview, strength: strength);
      } on Object {
        _blurCopyStrength.remove(session.path);
        continue;
      }
      if (!mounted || run != _blurJob) {
        image.dispose();
        return;
      }
      final old = _blurCopies[session.path];
      setState(() => _blurCopies[session.path] = image);
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    }
  }

  /// Opens the picker for one box of a four-photo frame. The chosen photo
  /// takes that box; a box with no photo yet fills the next free place.
  Future<void> _pickSlot(int slot) async {
    if (_picking || _template.slotCount <= 1) return;
    if (slot < 0 || slot >= _template.slotCount) return;
    setState(() => _picking = true);
    try {
      final path = await const PhotoImporter().pickFromGallery();
      if (path == null) return;
      final session = await widget.loader.load(path);
      if (!mounted) {
        session.dispose();
        unawaited(TempStorage.releasePickedFile(path));
        return;
      }
      PhotoSession? retired;
      setState(() {
        if (slot < _batch.length) {
          retired = _batch[slot];
          _batch[slot] = session;
          _exif.remove(retired!.path);
          _originalExif.remove(retired!.path);
        } else {
          _batch.add(session);
        }
        _picked.add(path);
        _picked.add(session.path);
        _exif[session.path] = session.exif;
        _originalExif[session.path] = session.exif;
      });
      final old = retired;
      if (old != null) {
        // The old frame can still paint for one frame after this rebuild.
        final oldCopy = _blurCopies.remove(old.path);
        _blurCopyStrength.remove(old.path);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          oldCopy?.dispose();
          old.dispose();
          unawaited(TempStorage.releasePickedFile(old.path));
        });
      }
      unawaited(_refreshBlur());
    } on Object catch (error) {
      _showMessage('That photo could not be added. $error');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  /// The frames to render. A multi-photo template uses the batch as its slots;
  /// every other template makes one frame per photo.
  List<_FrameJob> get _jobs {
    final slots = _template.slotCount;
    if (slots <= 1) {
      return [for (final session in _batch) _FrameJob(session, const [])];
    }
    if (_batch.length < slots) return const [];
    return [_FrameJob(_batch.first, _batch.sublist(1, slots))];
  }

  Future<ExportResult> _render(_FrameJob job) {
    return const FrameExporter().export(
      photoPath: job.photo.path,
      extraPhotoPaths: [for (final session in job.extras) session.path],
      template: _template,
      caption: _captionFor(job.photo),
      alignment: _alignment,
      paper: _paper,
      aspect: _aspect,
      look: _look,
    );
  }

  Future<void> _save() async {
    final jobs = _jobs;
    if (_batch.isEmpty || _exporting) return;
    if (jobs.isEmpty) {
      _showMessage(
        'This template needs ${_template.slotCount} photos. '
        'Add ${_template.slotCount - _batch.length} more first.',
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      ExportResult? last;
      var saved = 0;
      for (final job in jobs) {
        final result = await _render(job);
        await Gal.putImageBytes(
          result.bytes,
          name:
              'frames_${DateTime.now().millisecondsSinceEpoch}_$saved.'
              '${result.format.extension}',
        );
        last = result;
        saved++;
      }
      if (!mounted || last == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              saved == 1
                  ? 'Saved to Photos · ${last.format.label} '
                        '${last.pixelLabel} · ${last.sizeLabel}'
                  : 'Saved $saved frames · ${last.format.label} '
                        '${last.pixelLabel}',
            ),
            action: SnackBarAction(label: 'OPEN', onPressed: () => Gal.open()),
          ),
        );
    } on GalException catch (error) {
      _showMessage(
        error.type == GalExceptionType.permissionDenied
            ? 'Frames needs permission to add photos. Allow it in Settings, '
                  'then try again.'
            : 'The photo could not be saved. ${error.type.name}',
      );
    } on Object catch (error) {
      _showMessage('The frame could not be rendered. $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _share() async {
    final jobs = _jobs;
    if (_batch.isEmpty || _exporting) return;
    if (jobs.isEmpty) {
      _showMessage(
        'This template needs ${_template.slotCount} photos. '
        'Add ${_template.slotCount - _batch.length} more first.',
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final folder = await Directory.systemTemp.createTemp('frames_share');
      final files = <XFile>[];
      for (var index = 0; index < jobs.length; index++) {
        final result = await _render(jobs[index]);
        final file = File(
          '${folder.path}/frames_${index + 1}.${result.format.extension}',
        );
        await file.writeAsBytes(result.bytes, flush: true);
        files.add(XFile(file.path));
      }
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(files: files, text: 'Made with Frames'),
      );
    } on Object catch (error) {
      _showMessage('The frame could not be shared. $error');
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
            _bar(),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _bar() {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 6),
      child: Row(
        children: [
          const BackArrow(),
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: Text(
                  _template.name,
                  key: ValueKey(_template.id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(
                    color: palette.ink,
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    final error = _error;
    if (error != null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No frame yet',
                  style: AppText.title.copyWith(color: context.palette.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  error,
                  style: AppText.note.copyWith(color: context.palette.inkSoft),
                ),
                const SizedBox(height: 20),
                TextAction(
                  label: 'Choose another photo',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final session = _current;
    if (session == null) {
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.4),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape =
            constraints.maxWidth > constraints.maxHeight &&
            constraints.maxWidth >= 620;
        final preview = _preview(session);
        final panel = _panel(session);
        final tabs = EditorTabBar(
          tab: _tab,
          onTab: (tab) => setState(() => _tab = tab),
        );
        final strip = EditorFilmstrip(
          photos: [for (final entry in _batch) entry.preview],
          selected: _index,
          busy: _picking,
          onSelect: (index) => setState(() => _index = index),
          onAdd: _addPhoto,
          onRemove: _removePhoto,
        );
        final bottom = EditorBottomBar(
          onReset: _reset,
          onShare: _share,
          onSave: _save,
          onUndo: _undo,
          onPreview: () => _openFullPreview(session),
          saveLabel: _batch.length > 1 && _template.slotCount <= 1
              ? 'Save all frames'
              : 'Save frame',
          canUndo: _history.isNotEmpty,
          saving: _exporting,
          canReset: _isCustom,
        );

        if (landscape) {
          final panelWidth = (constraints.maxWidth * 0.36).clamp(300.0, 420.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        key: const Key('editor-preview'),
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                        child: Center(child: preview),
                      ),
                    ),
                    strip,
                  ],
                ),
              ),
              SizedBox(
                width: panelWidth,
                child: Column(
                  children: [
                    tabs,
                    Expanded(child: ScrollFade(child: panel)),
                    bottom,
                  ],
                ),
              ),
            ],
          );
        }

        final ratio = _frameAspect;
        final width = constraints.maxWidth - 24;
        final natural = ratio == null || !ratio.isFinite || ratio <= 0
            ? constraints.maxHeight * 0.48
            : width / ratio;
        // The frame takes the most room it can without hiding the controls,
        // and it keeps that size when the open tab changes.
        final cap = constraints.maxHeight >= 720 ? 0.52 : 0.40;
        final capHeight = constraints.maxHeight * cap;
        final height = natural.clamp(
          160.0,
          capHeight < 160.0 ? 160.0 : capHeight,
        );
        return Column(
          children: [
            SizedBox(
              key: const Key('editor-preview'),
              height: height,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
                child: Center(child: preview),
              ),
            ),
            strip,
            tabs,
            Expanded(child: ScrollFade(child: panel)),
            bottom,
          ],
        );
      },
    );
  }

  Widget _preview(PhotoSession session) {
    return AnimatedFramePreview(
      photo: session.preview,
      extraPhotos: _extraPhotos,
      blurPhoto: _blurFor(session),
      caption: _captionFor(session),
      template: _template,
      alignment: _alignment,
      paper: _paper,
      aspect: _aspect,
      look: _look,
      onSlotTap: _template.layout == FrameLayout.quad ? _pickSlot : null,
    );
  }

  /// A large, still look at the frame. The editor itself holds no full-screen
  /// gesture; the user opens this from the preview button.
  void _openFullPreview(PhotoSession session) {
    Navigator.of(context).push(
      appRoute(
        (context) => FullFrameScreen(
          photo: session.preview,
          extraPhotos: _extraPhotos,
          blurPhoto: _blurFor(session),
          caption: _captionFor(session),
          template: _template,
          alignment: _alignment,
          paper: _paper,
          aspect: _aspect,
          look: _look,
        ),
      ),
    );
  }

  Widget _panel(PhotoSession session) {
    final panel = switch (_tab) {
      EditorTab.templates => EditorTemplatesPanel(
        photo: session.preview,
        extraPhotos: _extraPhotos,
        blurPhoto: _blurFor(session),
        caption: _captionFor(session),
        look: _look,
        paper: _paper,
        aspect: _aspect,
        selectedId: _template.id,
        onSelect: _selectTemplate,
      ),
      EditorTab.layout => EditorLayoutPanel(
        placement: _placement,
        placementEditable: _placementEditable,
        markEditable: _markEditable,
        mark: _markEditable ? _look.mark : FrameMark.none,
        aspectLabel: _aspectLabel,
        detailsLabel: _detailsLabel,
        onPlacement: (placement) =>
            _commit(() => _look = _look.copyWith(placement: placement)),
        onMark: (mark) => _commit(() => _look = _look.copyWith(mark: mark)),
        onAspect: _openAspect,
        onDetails: _openDetails,
      ),
      EditorTab.content => EditorContentPanel(
        text: _text,
        signature: _signature,
        textBox: _textBox,
        alignment: _alignment ?? _template.captionAlignment,
        onEdit: _openText,
        onAlignment: (alignment) => _commit(() => _alignment = alignment),
      ),
      EditorTab.colour => EditorColourPanel(
        paper: _paper,
        templatePaper: _template.defaultPaper,
        templateColour: _template.paper,
        onStart: _beginPaperEdit,
        onChanged: _previewPaper,
        onEnd: _endPaperEdit,
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: KeyedSubtree(key: ValueKey(_tab), child: panel),
    );
  }
}
