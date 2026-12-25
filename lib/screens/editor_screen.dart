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
import '../guide/guide_controller.dart';
import '../guide/guide_overlay.dart';
import '../models/photo_exif.dart';
import '../services/blur_backdrop.dart';
import '../services/editor_session_store.dart';
import '../services/frame_exporter.dart';
import '../services/photo_importer.dart';
import '../services/photo_session.dart';
import '../services/temp_storage.dart';
import '../services/unsaved_work_reminder.dart';
import '../settings/custom_templates.dart';
import '../settings/settings_controller.dart';
import '../settings/template_favourites.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_frame_preview.dart';
import '../widgets/app_route.dart';
import '../widgets/editor_panels.dart';
import '../widgets/padded_fade.dart';
import '../widgets/full_frame_view.dart';
import '../widgets/primary_button.dart';
import '../widgets/scroll_fade.dart';
import 'aspect_ratio_screen.dart';
import 'editor_text_sheet.dart';
import 'metadata_edit_screen.dart';
import 'template_name_sheet.dart';

/// The one screen where a frame is made.
///
/// The frame, the photos and the controls each have a fixed place: the frame
/// never moves, the four panels take turns under it, and every action sits in
/// the bottom bar. The four-photo design takes one photo for each box.
class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.photoPath,
    this.loader = const PhotoSessionLoader(),
    this.importer = const PhotoImporter(),
    this.favouritesLoader,
    this.customTemplatesLoader,
    this.reminder = const UnsavedWorkReminder(),
    this.sessionStore = const EditorSessionStore(),
  }) : restore = null;

  /// Opens an editor from a saved unsaved session instead of a new photo.
  const EditorScreen.restore(
    EditorSession session, {
    super.key,
    this.loader = const PhotoSessionLoader(),
    this.importer = const PhotoImporter(),
    this.favouritesLoader,
    this.customTemplatesLoader,
    this.reminder = const UnsavedWorkReminder(),
    this.sessionStore = const EditorSessionStore(),
  }) : photoPath = '',
       restore = session;

  final String photoPath;

  /// Loads the photo. Replaced in render tests with a preloaded session.
  final PhotoSessionLoader loader;

  /// Opens the photo picker. Replaced in tests with a picker that returns a
  /// fixed path.
  final PhotoImporter importer;

  /// Reads the saved template pins. A null result means the read failed.
  /// Tests can hold the read open to check a quick pin made before the saved
  /// pins arrive.
  final Future<Set<String>?> Function()? favouritesLoader;

  /// Reads the user's saved templates. Tests can replace it.
  final Future<List<CustomTemplate>> Function()? customTemplatesLoader;

  /// Schedules or clears the unsaved work reminder. Tests replace it.
  final UnsavedWorkReminder reminder;

  /// Saves and clears the unsaved editor session. Tests replace it.
  final EditorSessionStore sessionStore;

  /// The session to restore. Null for a new editor.
  final EditorSession? restore;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

/// One change the editor can take back.
class _Snapshot {
  const _Snapshot({
    required this.template,
    required this.customTemplateId,
    required this.text,
    required this.signature,
    required this.textBox,
    required this.look,
    required this.paper,
    required this.aspect,
    required this.alignment,
    required this.exif,
  });

  final Map<String, PhotoExif> exif;
  final FrameTemplate template;
  final String? customTemplateId;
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

class _EditorScreenState extends State<EditorScreen>
    with WidgetsBindingObserver {
  /// The photos in slot order. A four-photo frame keeps a place for every box,
  /// so a null is an empty box. Other templates use the first slot only.
  final List<PhotoSession?> _slots = [];

  /// The EXIF in use for each photo. Editing the details changes one photo.
  final Map<String, PhotoExif> _exif = {};
  final Map<String, PhotoExif> _originalExif = {};

  /// Files this screen copied out of the picker, so they can be cleaned up.
  final Set<String> _picked = {};

  String? _error;
  bool _exporting = false;
  bool _picking = false;

  /// The frame state written by the last finished save. Until then, any
  /// choice that differs from the first loaded photo is unsaved work.
  _Snapshot? _savedSnapshot;
  int _savedRevision = 0;

  /// Counts photo picks after the first photo opens. Replacing or adding a
  /// photo is unsaved work, also after a save.
  int _photoRevision = 0;

  /// True while the app is in the background. A reminder is wanted only then,
  /// with unsaved work and notifications on.
  bool _inBackground = false;

  /// True while a saved session is still loading its photos.
  bool _restoring = false;

  /// Session writes run in order, so a save cannot land after a later clear.
  Future<void> _sessionQueue = Future<void>.value();
  SettingsController? _settings;

  FrameTemplate _template = paperTemplate;

  /// The user template the frame came from, if any. It gives the frame its
  /// title and a place to rename or delete the template.
  List<CustomTemplate> _customTemplates = const [];
  String? _selectedCustomId;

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

  /// The state before a border drag, kept whole so undo takes back one drag.
  _Snapshot? _borderEdit;

  /// Drives the change checks of the blur paper. A strength the user picked
  /// makes one new soft copy per photo; the copy from open is used at the
  /// default strength, so the common case costs no extra memory.
  final Map<String, ui.Image> _blurCopies = {};
  final Map<String, double> _blurCopyStrength = {};
  int _blurJob = 0;

  EditorTab _tab = EditorTab.templates;

  /// Template ids the user pinned. They sit at the top of the grid.
  Set<String> _favourites = {};

  /// True when the saved pins have arrived. A pin made before then is kept in
  /// [_favouriteChanges] and merged with the saved set.
  bool _favouritesLoaded = false;

  /// False after a failed read. The user's pins still show, but no write can
  /// wipe the saved pins that could not be read.
  bool _favouritesCanSave = false;
  final Map<String, bool> _favouriteChanges = {};

  /// Writes run in order, so a load merge cannot land after a newer pin.
  Future<void> _favouriteWrites = Future<void>.value();

  /// The tour lights up these places, one step at a time.
  final GlobalKey _guidePreview = GlobalKey();
  final GlobalKey _guideTabs = GlobalKey();
  final GlobalKey _guidePanel = GlobalKey();
  final GlobalKey _guideActions = GlobalKey();
  GuideController? _guide;

  Future<void> _loadFavourites() async {
    Set<String>? saved;
    try {
      saved = await (widget.favouritesLoader ?? TemplateFavourites.load)();
    } on Object {
      saved = null;
    }

    if (saved == null) {
      // Keep the quick pins on screen, but never write over a set that could
      // not be read. A later toggle also stays session-only.
      if (!mounted) return;
      setState(() {
        _favouritesLoaded = true;
        _favouriteChanges.clear();
      });
      return;
    }

    // A quick pin or unpin made before the read finished wins over the saved
    // value. The other saved pins stay.
    final merged = {...saved};
    final hadChanges = _favouriteChanges.isNotEmpty;
    for (final entry in _favouriteChanges.entries) {
      if (entry.value) {
        merged.add(entry.key);
      } else {
        merged.remove(entry.key);
      }
    }
    _favourites = merged;
    _favouritesCanSave = true;
    _favouriteChanges.clear();

    if (!mounted) {
      // The editor closed while the read was open. The merge still keeps the
      // quick pin and the saved pins.
      if (hadChanges) _saveFavourites();
      return;
    }
    setState(() => _favouritesLoaded = true);
    if (hadChanges) _saveFavourites();
  }

  void _toggleFavourite(FrameTemplate template) {
    final next = {..._favourites};
    final pin = !next.remove(template.id);
    if (pin) next.add(template.id);
    setState(() => _favourites = next);

    if (!_favouritesLoaded) {
      // The saved pins are still on their way. Keep this choice for the merge,
      // so the load cannot overwrite it and a save cannot wipe the saved set.
      _favouriteChanges[template.id] = pin;
      return;
    }
    _saveFavourites();
  }

  void _saveFavourites() {
    if (!_favouritesCanSave) return;
    final snapshot = {..._favourites};
    _favouriteWrites = _favouriteWrites.then(
      (_) => TemplateFavourites.save(snapshot),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = SettingsScope.maybeOf(context);
    final guide = GuideScope.maybeOf(context);
    if (identical(guide, _guide)) return;
    _guide?.removeListener(_onGuideStep);
    _guide = guide;
    _guide?.addListener(_onGuideStep);
    _onGuideStep();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _inBackground = true;
      _persistSession();
      unawaited(_scheduleReminder());
    } else if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.detached) {
      _inBackground = false;
      unawaited(_cancelReminder());
    }
  }

  /// Saves the unsaved frame for a cold start, or clears a stale record when
  /// there is no unsaved work.
  void _persistSession() {
    if (_restoring) return;
    if (!_hasUnsavedWork) {
      _queueSession(widget.sessionStore.clearRecord);
      return;
    }
    final slots = <EditorSessionSlot?>[
      for (final session in _slots)
        session == null
            ? null
            : EditorSessionSlot(path: session.path, exif: _exifFor(session)),
    ];
    final session = EditorSession(
      templateId: _template.id,
      customTemplateId: _selectedCustomId,
      text: _text,
      signature: _signature,
      textBox: _textBox,
      look: _look,
      paper: _paper,
      aspect: _aspect,
      alignment: _alignment,
      slots: slots,
    );
    _queueSession(() => widget.sessionStore.save(session));
  }

  void _queueSession(Future<void> Function() action) {
    _sessionQueue = _sessionQueue.then((_) async {
      try {
        await action();
      } on Object {
        // A missed session write never breaks the editor.
      }
    });
  }

  bool get _hasUnsavedWork {
    final saved = _savedSnapshot;
    if (saved == null) {
      return _photoRevision > 0 ||
          _template.id != paperTemplate.id ||
          _isCustom;
    }
    return _photoRevision != _savedRevision || !_sameFrame(_snapshot(), saved);
  }

  bool get _wantsReminder =>
      mounted &&
      _inBackground &&
      _hasUnsavedWork &&
      (_settings?.notificationsEnabled ?? false);

  /// Leaves one reminder when the app goes to the background with changes
  /// that have not been saved. The phone replaces any older alarm.
  Future<void> _scheduleReminder() async {
    if (!_wantsReminder) return;
    final reminder = widget.reminder;
    try {
      final scheduled = await reminder.schedule();
      // A save, a return or a newer request may have landed while the phone
      // was scheduling. Remove the alarm if it is no longer wanted.
      if (scheduled && !_wantsReminder) await reminder.cancel();
    } on Object {
      // A missed reminder never breaks the editor.
    }
  }

  Future<void> _cancelReminder() async {
    try {
      await widget.reminder.cancel();
    } on Object {
      // A cancelled reminder is best effort.
    }
  }

  /// A finished save clears the reminder and stores the frame it saved, so
  /// undoing back to that frame is not unsaved work.
  void _markSaved() {
    _savedSnapshot = _snapshot();
    _savedRevision = _photoRevision;
    _queueSession(widget.sessionStore.clearRecord);
    unawaited(_cancelReminder());
  }

  /// Opens the panel a guide step talks about, so the words match the page.
  void _onGuideStep() {
    final step = _guide?.current;
    if (step == null || step.screen != GuideScreen.editor || !mounted) return;
    final tab = step.tab;
    if (tab == null) return;
    final target = EditorTab.values[tab.clamp(0, EditorTab.values.length - 1)];
    if (target != _tab) setState(() => _tab = target);
  }

  /// The photos that fill the frame.
  List<PhotoSession> get _photos => _slots.whereType<PhotoSession>().toList();

  /// The photo of the first box. It sets the text and the frame tools, because
  /// a four-photo frame takes its caption from that photo.
  PhotoSession? get _current => _slots.isEmpty ? null : _slots.first;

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
  /// signature and the text box the user set.
  FrameCaption _captionFor(PhotoSession session) =>
      _baseCaption(session)
          .withText(_text)
          .withNotes(signature: _signature, textBox: _textBox);

  /// The photos in the other boxes, in order. A null is an empty box; the
  /// preview draws a quiet tile there.
  List<ui.Image?> get _extraPhotos => [
    for (
      var slot = 1;
      slot < _template.slotCount && slot < _slots.length;
      slot++
    )
      _slots[slot]?.preview,
  ];

  bool get _isCustom =>
      !_look.isEmpty ||
      !_text.isEmpty ||
      _signature != null ||
      _textBox != null ||
      _paper != null ||
      _aspect != null ||
      _alignment != null ||
      _metadataEdited;

  bool get _metadataEdited {
    if (_exif.length != _originalExif.length) return true;
    for (final entry in _exif.entries) {
      if (entry.value != _originalExif[entry.key]) return true;
    }
    return false;
  }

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
    if (!exif.hasDisplayedMetadata) return 'No EXIF';
    return exif.tagCount > 0 ? '${exif.tagCount} tags' : 'Edited';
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

  // The museum presets set their own label in the bottom mat, so the caption
  // position and the mark do not apply to them.
  bool get _placementEditable =>
      _template.layout == FrameLayout.standard &&
      !_template.splitCaption &&
      _template.captionStyle == CaptionStyle.classic;

  bool get _markEditable =>
      _template.layout == FrameLayout.standard &&
      _template.captionStyle == CaptionStyle.classic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final restore = widget.restore;
    if (restore != null) {
      _restoring = true;
      unawaited(_restore(restore));
    } else {
      _load();
    }
    _loadFavourites();
    _loadCustomTemplates();
  }

  /// Reads the user's saved templates. A failed read leaves the built-in
  /// designs and keeps the editor usable.
  Future<void> _loadCustomTemplates() async {
    List<CustomTemplate> loaded = const [];
    try {
      loaded = await (widget.customTemplatesLoader ?? CustomTemplates.load)();
    } on Object {
      loaded = const [];
    }
    if (!mounted) return;
    setState(() {
      _customTemplates = loaded;
    });
  }

  Future<void> _load() async {
    try {
      final session = await widget.loader.load(widget.photoPath);
      if (!mounted) {
        session.dispose();
        unawaited(TempStorage.releasePickedFile(widget.photoPath));
        return;
      }
      setState(() {
        _slots.add(session);
        _picked.add(widget.photoPath);
        _picked.add(session.path);
        _exif[session.path] = session.exif;
        _originalExif[session.path] = session.exif;
      });
    } on Object catch (error) {
      // The picker copy is not in `_picked` if the load failed. Remove it now,
      // so a broken photo does not stay in the cache.
      unawaited(TempStorage.releasePickedFile(widget.photoPath));
      if (mounted) {
        setState(() => _error = 'This photo could not be opened.\n$error');
      }
    }
  }

  /// Loads the saved photos and puts the saved frame state back.
  Future<void> _restore(EditorSession saved) async {
    final loaded = <PhotoSession?>[];
    void disposeLoaded() {
      for (final session in loaded.whereType<PhotoSession>()) {
        session.dispose();
      }
    }

    try {
      for (final slot in saved.slots) {
        if (slot == null) {
          loaded.add(null);
          continue;
        }
        loaded.add(await widget.loader.load(slot.path));
      }
      if (!mounted) {
        disposeLoaded();
        return;
      }
      final template = frameTemplates.firstWhere(
        (item) => item.id == saved.templateId,
        orElse: () => paperTemplate,
      );
      setState(() {
        _template = template;
        _selectedCustomId = saved.customTemplateId;
        _text = saved.text;
        _signature = saved.signature;
        _textBox = saved.textBox;
        _look = saved.look;
        _paper = saved.paper;
        _aspect = saved.aspect;
        _alignment = saved.alignment;
        _slots
          ..clear()
          ..addAll(loaded);
        for (var index = 0; index < loaded.length; index++) {
          final session = loaded[index];
          if (session == null) continue;
          _exif[session.path] = saved.slots[index]?.exif ?? session.exif;
          _originalExif[session.path] = session.exif;
        }
        // The saved frame was unsaved work. Keep that status until a save.
        _photoRevision = 1;
      });
      _restoring = false;
      if (_inBackground) {
        unawaited(_scheduleReminder());
      } else {
        unawaited(_cancelReminder());
      }
      unawaited(_refreshBlur());
    } on Object catch (error) {
      _restoring = false;
      disposeLoaded();
      _queueSession(widget.sessionStore.clear);
      unawaited(_cancelReminder());
      if (mounted) {
        setState(() {
          _slots.clear();
          _error = 'This frame could not be restored.\n$error';
        });
      }
    }
  }

  @override
  void dispose() {
    _inBackground = false;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_cancelReminder());
    _guide?.removeListener(_onGuideStep);
    for (final image in _blurCopies.values) {
      image.dispose();
    }
    for (final session in _photos.toSet()) {
      session.dispose();
    }
    for (final path in _picked) {
      unawaited(TempStorage.releasePickedFile(path));
    }
    _queueSession(widget.sessionStore.clear);
    super.dispose();
  }

  _Snapshot _snapshot() => _Snapshot(
    template: _template,
    customTemplateId: _selectedCustomId,
    text: _text,
    signature: _signature,
    textBox: _textBox,
    look: _look,
    paper: _paper,
    aspect: _aspect,
    alignment: _alignment,
    exif: Map<String, PhotoExif>.of(_exif),
  );

  /// True when two frame states paint the same result.
  bool _sameFrame(_Snapshot a, _Snapshot b) {
    if (a.template.id != b.template.id ||
        a.text != b.text ||
        a.signature != b.signature ||
        a.textBox != b.textBox ||
        a.look != b.look ||
        a.paper != b.paper ||
        a.aspect != b.aspect ||
        a.alignment != b.alignment ||
        a.exif.length != b.exif.length) {
      return false;
    }
    for (final entry in a.exif.entries) {
      final other = b.exif[entry.key];
      if (other == null || entry.value != other) return false;
    }
    return true;
  }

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
      _selectedCustomId = snapshot.customTemplateId;
      _text = snapshot.text;
      _signature = snapshot.signature;
      _textBox = snapshot.textBox;
      _look = snapshot.look;
      _paper = snapshot.paper;
      _aspect = snapshot.aspect;
      _alignment = snapshot.alignment;
      _exif
        ..clear()
        ..addAll(snapshot.exif);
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
      _exif
        ..clear()
        ..addAll(_originalExif);
    });
    unawaited(_refreshBlur());
  }

  Future<void> _openText(EditorTextField field) async {
    final session = _current;
    if (session == null) return;
    final base = _baseCaption(session);
    final templateHeadline = _template.defaultHeadline;
    final templateSignature = _template.defaultSignature;
    final fileHeadline = base.headline;
    final hasFileHeadline = fileHeadline?.trim().isNotEmpty ?? false;
    final hasTemplateHeadline = templateHeadline?.trim().isNotEmpty ?? false;
    final baseHeadline = hasFileHeadline ? fileHeadline : null;
    final String value;
    final String fromFile;
    final bool fromTemplate;
    switch (field) {
      case EditorTextField.headline:
        value = _text.headline ?? baseHeadline ?? templateHeadline ?? '';
        fromFile =
            baseHeadline ?? (hasTemplateHeadline ? templateHeadline! : '');
        fromTemplate = baseHeadline == null && hasTemplateHeadline;
      case EditorTextField.details:
        value = _text.details ?? base.details;
        fromFile = base.details;
        fromTemplate = false;
      case EditorTextField.date:
        value = _text.date ?? base.dateLine ?? '';
        fromFile = base.dateLine ?? '';
        fromTemplate = false;
      case EditorTextField.signature:
        value = _signature ?? templateSignature ?? '';
        fromFile = '';
        fromTemplate = false;
      case EditorTextField.textBox:
        value = _textBox ?? '';
        fromFile = '';
        fromTemplate = false;
    }
    final result = await showEditorTextSheet(
      context,
      field: field,
      value: value,
      fromFile: fromFile,
      fromTemplate: fromTemplate,
    );
    if (result == null || !mounted) return;
    if (result.action == EditorTextAction.useFile) {
      _commit(() {
        switch (field) {
          case EditorTextField.headline:
            _text = _text.copyWith(clearHeadline: true);
          case EditorTextField.details:
            _text = _text.copyWith(clearDetails: true);
          case EditorTextField.date:
            _text = _text.copyWith(clearDate: true);
          case EditorTextField.signature:
            _signature = null;
          case EditorTextField.textBox:
            _textBox = null;
        }
      });
      return;
    }
    final typed = result.text;
    final clear =
        result.action == EditorTextAction.clear || typed.trim().isEmpty;
    _commit(() {
      switch (field) {
        case EditorTextField.headline:
          _text = _text.copyWith(headline: clear ? '' : typed);
        case EditorTextField.details:
          _text = _text.copyWith(details: clear ? '' : typed);
        case EditorTextField.date:
          _text = _text.copyWith(date: clear ? '' : typed);
        case EditorTextField.signature:
          _signature = clear ? (templateSignature != null ? '' : null) : typed;
        case EditorTextField.textBox:
          _textBox = clear ? null : typed;
      }
    });
  }

  /// Takes the "No EXIF camera data" line off the frame, or puts it back.
  /// A photo with no camera data gets a clean caption when the user asks.
  void _toggleNoExif() {
    final hidden = _text.details != null && _text.details!.trim().isEmpty;
    _commit(() {
      _text = hidden
          ? _text.copyWith(clearDetails: true)
          : _text.copyWith(details: '');
    });
  }

  Future<void> _openAspect() async {
    final session = _current;
    if (session == null || _picking) return;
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
          palette: session.palette,
          look: _look,
        ),
      ),
    );
    if (result != null && mounted && result.aspect != _aspect) {
      _commit(() => _aspect = result.aspect);
    }
  }

  Future<void> _openDetails() async {
    final session = _current;
    if (session == null || _picking) return;
    final exif = _exifFor(session);
    final original = _originalExif[session.path] ?? exif;
    final result = await Navigator.of(context).push<PhotoExif>(
      appRoute((context) => MetadataEditScreen(exif: exif, original: original)),
    );
    if (result != null && mounted) {
      _commit(() => _exif[session.path] = result);
    }
  }

  /// The saved template the frame came from, or null for a built-in design.
  CustomTemplate? get _activeCustomTemplate {
    final id = _selectedCustomId;
    if (id == null) return null;
    for (final item in _customTemplates) {
      if (item.id == id) return item;
    }
    return null;
  }

  String get _templateTitle => _activeCustomTemplate?.name ?? _template.name;

  void _selectTemplate(FrameTemplate template) {
    _guide?.tapped('template');
    if (template.id == _template.id && _selectedCustomId == null) return;
    _commit(() {
      _template = template;
      _selectedCustomId = null;
      _alignment = null;
      _look = _look.copyWith(clearPlacement: true);
    });
    unawaited(_refreshBlur());
  }

  bool _matchesCustomTemplate(CustomTemplate custom) =>
      _selectedCustomId == custom.id &&
      _template.id == custom.templateId &&
      _look == custom.look &&
      _paper == custom.paper &&
      _aspect == custom.aspect &&
      _alignment == custom.alignment;

  /// Applies a user template to the current photo. It keeps the photo's own
  /// words, so only the look of the frame changes.
  void _selectCustomTemplate(CustomTemplate custom) {
    _guide?.tapped('template');
    if (_matchesCustomTemplate(custom)) return;
    final base = frameTemplates.firstWhere(
      (item) => item.id == custom.templateId,
      orElse: () => paperTemplate,
    );
    _commit(() {
      _template = base;
      _selectedCustomId = custom.id;
      _look = custom.look;
      _paper = custom.paper;
      _aspect = custom.aspect;
      _alignment = custom.alignment;
    });
    unawaited(_refreshBlur());
  }

  /// Saves the current design under a name the user types. The words of the
  /// frame stay out of the template, so a new photo brings its own details.
  Future<void> _saveTemplateAs() async {
    final result = await showTemplateNameSheet(
      context,
      title: 'Save as template',
      actionLabel: 'Save template',
    );
    if (result == null || !mounted) return;
    final name = result.name.trim();
    if (name.isEmpty) return;
    final custom = CustomTemplate(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      templateId: _template.id,
      look: _look,
      paper: _paper,
      aspect: _aspect,
      alignment: _alignment,
    );
    final next = [custom, ..._customTemplates];
    setState(() {
      _customTemplates = next;
      _selectedCustomId = custom.id;
    });
    final saved = await CustomTemplates.save(next);
    if (!mounted) return;
    _showMessage(
      saved
          ? 'Template saved as "$name". Long press it to rename or delete.'
          : 'Template saved for this session only.',
    );
  }

  /// Renames or deletes a user template. A long press on its card opens this.
  Future<void> _manageCustomTemplate(CustomTemplate custom) async {
    final result = await showTemplateNameSheet(
      context,
      title: 'Rename template',
      actionLabel: 'Rename',
      initialName: custom.name,
      allowDelete: true,
    );
    if (result == null || !mounted) return;
    if (result.delete) {
      await _deleteCustomTemplate(custom);
      return;
    }
    final name = result.name.trim();
    if (name.isEmpty || name == custom.name) return;
    final next = [
      for (final item in _customTemplates)
        item.id == custom.id ? item.copyWith(name: name) : item,
    ];
    setState(() => _customTemplates = next);
    final saved = await CustomTemplates.save(next);
    if (!mounted) return;
    if (!saved) _showMessage('The new name is kept for this session only.');
  }

  Future<void> _deleteCustomTemplate(CustomTemplate custom) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) {
        final palette = dialog.palette;
        return AlertDialog(
          backgroundColor: palette.paper,
          title: Text(
            'Delete template?',
            style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
          ),
          content: Text(
            'Delete "${custom.name}"? Your current frame stays as it is.',
            style: AppText.note.copyWith(color: palette.inkSoft),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final next = _customTemplates
        .where((item) => item.id != custom.id)
        .toList();
    setState(() {
      _customTemplates = next;
      if (_selectedCustomId == custom.id) _selectedCustomId = null;
    });
    await CustomTemplates.save(next);
    if (mounted) _showMessage('Template deleted.');
  }

  void _beginBorderEdit() => _borderEdit = _snapshot();

  void _previewBorder(double value) => setState(() {
    _look = _look.copyWith(border: value.clamp(0.0, maxBorderFraction));
  });

  void _endBorderEdit() {
    final start = _borderEdit;
    _borderEdit = null;
    if (start == null || start.look == _look) return;
    setState(() {
      _history.add(start);
    });
  }

  void _beginPaperEdit() => _paperEdit = _snapshot();

  void _endPaperEdit() {
    final start = _paperEdit;
    _paperEdit = null;
    if (start == null || start.paper == _paper) return;
    setState(() {
      _history.add(start);
    });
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

    for (final session in _slots.whereType<PhotoSession>()) {
      if ((_blurCopyStrength[session.path] ?? defaultStrength) == strength) {
        continue;
      }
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
      _blurCopyStrength[session.path] = strength;
      final old = _blurCopies[session.path];
      setState(() => _blurCopies[session.path] = image);
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    }
  }

  /// Opens the picker for one box of a four-photo frame. The chosen photo
  /// takes the box the user tapped, even when the boxes before it are empty.
  Future<void> _pickSlot(int slot) async {
    if (_picking || _template.slotCount <= 1) return;
    if (slot < 0 || slot >= _template.slotCount) return;
    setState(() => _picking = true);
    try {
      final path = await widget.importer.pickFromGallery();
      if (path == null) return;
      _picked.add(path);
      final PhotoSession session;
      try {
        session = await widget.loader.load(path);
      } on Object catch (error) {
        _picked.remove(path);
        unawaited(TempStorage.releasePickedFile(path));
        _showMessage('That photo could not be added. $error');
        return;
      }
      if (!mounted) {
        session.dispose();
        unawaited(TempStorage.releasePickedFile(path));
        return;
      }
      PhotoSession? retired;
      setState(() {
        // Keep a place for every box before the one tapped, so the chosen
        // photo lands in the box the user touched.
        _photoRevision++;
        while (_slots.length < slot) {
          _slots.add(null);
        }
        if (slot < _slots.length) {
          final old = _slots[slot];
          retired = old;
          _slots[slot] = session;
          if (old != null && !identical(old, session)) {
            _exif.remove(old.path);
            _originalExif.remove(old.path);
          }
        } else {
          _slots.add(session);
        }
        _picked.add(session.path);
        _exif[session.path] = session.exif;
        _originalExif[session.path] = session.exif;
      });
      final old = retired;
      if (old != null && !identical(old, session)) {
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

  /// The frame to render: one photo, or the four boxes of a quad.
  List<_FrameJob> get _jobs {
    final photo = _current;
    if (photo == null) return const [];
    final slots = _template.slotCount;
    if (slots <= 1) return [_FrameJob(photo, const [])];
    if (_slots.length < slots) return const [];
    final grid = _slots.take(slots).toList();
    if (grid.contains(null)) return const [];
    return [
      _FrameJob(grid.first!, [for (final session in grid.skip(1)) session!]),
    ];
  }

  Future<ExportResult> _render(_FrameJob job) {
    final exporter = job.extras.isEmpty
        ? const FrameExporter()
        : const FrameExporter(maxPhotoLongEdge: 3000);
    return exporter.export(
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
    if (_slots.isEmpty || _exporting || _picking) return;
    if (jobs.isEmpty) {
      _showMessage(
        'This template needs ${_template.slotCount} photos. '
        'Add ${_template.slotCount - _photos.length} more first.',
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      ExportResult? last;
      var saved = 0;
      for (final job in jobs) {
        final result = await _render(job);
        // Gal adds the extension itself; a name that ends in `.jpg` would
        // land in the gallery as `name.jpg.jpg`.
        await Gal.putImageBytes(
          result.bytes,
          name: 'EXIFolio_${DateTime.now().millisecondsSinceEpoch}_$saved',
        );
        last = result;
        saved++;
      }
      if (last == null) return;
      _markSaved();
      if (!mounted) return;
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
      // The open editor still needs its own source files. Remove every other
      // picker copy now, so a finished session leaves no cache behind.
      unawaited(TempStorage.cleanPickerCache(keep: _picked));
    } on GalException catch (error) {
      _showMessage(
        error.type == GalExceptionType.permissionDenied
            ? 'EXIFolio needs permission to add photos. Allow it in Settings, '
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
    if (_slots.isEmpty || _exporting || _picking) return;
    if (jobs.isEmpty) {
      _showMessage(
        'This template needs ${_template.slotCount} photos. '
        'Add ${_template.slotCount - _photos.length} more first.',
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final cache = await TempStorage.cacheDirectory();
      final folder = await cache.createTemp('exifolio_share');
      final files = <XFile>[];
      for (var index = 0; index < jobs.length; index++) {
        final result = await _render(jobs[index]);
        final file = File(
          '${folder.path}/EXIFolio_${index + 1}.${result.format.extension}',
        );
        await file.writeAsBytes(result.bytes, flush: true);
        files.add(XFile(file.path));
      }
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(files: files, text: 'Made with EXIFolio'),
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
    return PopScope(
      canPop: !_exporting,
      child: Scaffold(
        body: AbsorbPointer(
          absorbing: _exporting,
          child: Stack(
            children: [
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final landscape =
                        constraints.maxWidth > constraints.maxHeight &&
                        constraints.maxWidth >= 560;
                    return landscape
                        ? _landscape(constraints)
                        : _portrait(constraints);
                  },
                ),
              ),
              if (_guide != null)
                GuideOverlay(
                  guide: _guide!,
                  screen: GuideScreen.editor,
                  targets: {
                    'editor-preview': _guidePreview,
                    'editor-tabs': _guideTabs,
                    'editor-panel': _guidePanel,
                    'editor-actions': _guideActions,
                  },
                ),
            ],
          ),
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
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  // The padded fade sits inside the slide, so its ground
                  // moves with the name while the name is fading.
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.16),
                      end: Offset.zero,
                    ).animate(animation),
                    child: PaddedFadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                  ),
                  child: Text(
                    _templateTitle,
                    key: ValueKey(
                      '${_template.id}-${_activeCustomTemplate?.id ?? ''}-'
                      '$_templateTitle',
                    ),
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
          ),
          IconAction(
            icon: Icons.bookmark_add_outlined,
            tooltip: 'Save as template',
            onPressed: _saveTemplateAs,
          ),
        ],
      ),
    );
  }

  /// The frame and the controls in portrait. The preview takes the room the
  /// controls leave. The panel fits its page up to one limit, and changes size
  /// only through an animation, so the frame never jumps.
  Widget _portrait(BoxConstraints constraints) {
    final session = _current;
    final panel = session == null ? null : _panel(session);
    return Column(
      children: [
        _bar(),
        Expanded(
          child: session == null || panel == null
              ? KeyedSubtree(key: _guidePreview, child: _body())
              : Column(
                  children: [
                    Expanded(
                      child: KeyedSubtree(
                        key: _guidePreview,
                        child: Padding(
                          key: const Key('editor-preview'),
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
                          child: Center(child: _preview(session)),
                        ),
                      ),
                    ),
                    _tabRow(),
                    KeyedSubtree(
                      key: _guidePanel,
                      // One fixed height for every tab: the frame and the tab
                      // row never shift when the panel changes. A short page
                      // keeps its white space, which is calmer than a jump.
                      child: SizedBox(
                        height: (constraints.maxHeight * 0.31).clamp(
                          206.0,
                          286.0,
                        ),
                        child: ScrollFade(child: panel),
                      ),
                    ),
                    KeyedSubtree(
                      key: _guideActions,
                      child: _bottomBar(session),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  /// The frame and the controls in landscape. The preview column is just wide
  /// enough for the frame, so the panel takes every other pixel.
  Widget _landscape(BoxConstraints constraints) {
    final session = _current;
    final panel = session == null ? null : _panel(session);
    if (session == null || panel == null) {
      return Column(
        children: [
          _bar(),
          Expanded(
            child: KeyedSubtree(key: _guidePreview, child: _body()),
          ),
        ],
      );
    }
    final frameHeight = (constraints.maxHeight - 74).clamp(120.0, 4000.0);
    final ratio = _frameAspect;
    final frameWidth = ratio == null || !ratio.isFinite || ratio <= 0
        ? frameHeight * 0.72
        : frameHeight * ratio;
    final previewWidth = (frameWidth + 32).clamp(
      240.0,
      (constraints.maxWidth - 340).clamp(240.0, double.infinity),
    );
    return Row(
      children: [
        SizedBox(
          width: previewWidth,
          child: Column(
            children: [
              _bar(),
              Expanded(
                child: Padding(
                  key: const Key('editor-preview'),
                  padding: const EdgeInsets.fromLTRB(10, 0, 4, 10),
                  child: Center(child: _preview(session)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              _tabRow(),
              Expanded(
                child: KeyedSubtree(
                  key: _guidePanel,
                  child: ScrollFade(child: panel),
                ),
              ),
              KeyedSubtree(key: _guideActions, child: _bottomBar(session)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body() {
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
    return const Center(
      child: SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 1.4),
      ),
    );
  }

  Widget _tabRow() => KeyedSubtree(
    key: _guideTabs,
    child: EditorTabBar(
      tab: _tab,
      onTab: (tab) {
        setState(() => _tab = tab);
        _guide?.tapped('tab');
      },
    ),
  );

  Widget _bottomBar(PhotoSession session) => EditorBottomBar(
    onReset: _tapThen('bottom', _reset),
    onShare: _tapThen('bottom', _share),
    onSave: _tapThen('bottom', _save),
    onUndo: _tapThen('bottom', _undo),
    onPreview: _tapThen('bottom', () => _openFullPreview(session)),
    saveLabel: 'Save frame',
    canUndo: _history.isNotEmpty,
    saving: _exporting,
    canReset: _isCustom,
  );

  /// Runs an action, and lets the tour see the tap first.
  VoidCallback _tapThen(String action, VoidCallback run) {
    return () {
      _guide?.tapped(action);
      run();
    };
  }

  Widget _preview(PhotoSession session) {
    return RepaintBoundary(
      key: const Key('editor-preview-canvas'),
      child: AnimatedFramePreview(
        photo: session.preview,
        extraPhotos: _extraPhotos,
        blurPhoto: _blurFor(session),
        caption: _captionFor(session),
        template: _template,
        alignment: _alignment,
        paper: _paper,
        palette: session.palette,
        aspect: _aspect,
        look: _look,
        onSlotTap: _template.layout == FrameLayout.quad ? _pickSlot : null,
      ),
    );
  }

  /// A large, still look at the frame. The editor itself holds no full-screen
  /// gesture; the user opens this from the preview button.
  void _openFullPreview(PhotoSession session) {
    if (_picking) return;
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
          palette: session.palette,
          aspect: _aspect,
          look: _look,
        ),
      ),
    );
  }

  Widget _panel(PhotoSession session) {
    final base = _baseCaption(session);
    final panel = switch (_tab) {
      EditorTab.templates => EditorTemplatesPanel(
        photo: session.preview,
        extraPhotos: _extraPhotos,
        blurPhoto: _blurFor(session),
        caption: _captionFor(session),
        look: _look,
        paper: _paper,
        palette: session.palette,
        aspect: _aspect,
        selectedId: _template.id,
        onSelect: _selectTemplate,
        favouriteIds: _favourites,
        onFavourite: _toggleFavourite,
        customTemplates: _customTemplates,
        selectedCustomId: _selectedCustomId,
        onSelectCustom: _selectCustomTemplate,
        onManageCustom: _manageCustomTemplate,
      ),
      EditorTab.layout => EditorLayoutPanel(
        placement: _placement,
        placementEditable: _placementEditable,
        markEditable: _markEditable,
        mark: _markEditable ? _look.mark : FrameMark.none,
        aspectLabel: _aspectLabel,
        detailsLabel: _detailsLabel,
        border: _look.border,
        defaultBorder: defaultBorderFraction(_template),
        onPlacement: (placement) =>
            _commit(() => _look = _look.copyWith(placement: placement)),
        onMark: (mark) => _commit(() => _look = _look.copyWith(mark: mark)),
        onAspect: _openAspect,
        onDetails: _openDetails,
        onBorderStart: _beginBorderEdit,
        onBorderChanged: _previewBorder,
        onBorderEnd: _endBorderEdit,
      ),
      EditorTab.content => EditorContentPanel(
        text: _text,
        signature: _signature,
        textBox: _textBox,
        baseHeadline: base.headline,
        baseDetails: base.details,
        baseDate: base.dateLine,
        defaultHeadline: _template.defaultHeadline,
        defaultSignature: _template.defaultSignature,
        alignment: _alignment ?? _template.captionAlignment,
        noExif: base.details == FrameCaption.noExif,
        showDetails: _template.captionStyle != CaptionStyle.handwritten,
        showDate: _template.captionStyle != CaptionStyle.handwritten,
        showAlignment: _template.captionStyle != CaptionStyle.handwritten,
        onEdit: _openText,
        onAlignment: (alignment) => _commit(() => _alignment = alignment),
        onHideNoExif: _toggleNoExif,
      ),
      EditorTab.colour => EditorColourPanel(
        paper: _paper,
        templatePaper: _template.defaultPaper,
        templateColour: _template.paper,
        photoPalette: session.palette,
        onStart: _beginPaperEdit,
        onChanged: _previewPaper,
        onEnd: _endPaperEdit,
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      // A fade-through: the old panel leaves before the new one shows, so two
      // sets of controls never sit on top of each other. The tab bar and the
      // frame stay still. The stack is top-aligned, so the new panel never
      // sits lower than the old one while it fades in.
      switchInCurve: const Interval(0.5, 1, curve: Curves.easeOutCubic),
      switchOutCurve: const Interval(0.5, 1, curve: Curves.easeInCubic),
      transitionBuilder: (child, animation) =>
          PaddedFadeTransition(opacity: animation, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey(_tab), child: panel),
    );
  }
}
