import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../changelog.dart';
import '../guide/guide_controller.dart';
import '../guide/guide_overlay.dart';
import '../services/app_updater.dart';
import '../services/editor_session_store.dart';
import '../services/heif_support.dart';
import '../services/photo_importer.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/app_route.dart';
import '../widgets/padded_fade.dart';
import '../widgets/pixel_scroll.dart';
import '../widgets/changelog_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/update_prompt.dart';
import '../widgets/wordmark.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';
import 'strip_screen.dart';

/// The first screen: the wordmark, one line of type, what the app reads from
/// the file, and the one action at thumb height near the bottom.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.restoredSession});

  /// A saved unsaved editor session to open after the first frame.
  final EditorSession? restoredSession;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  bool _picking = false;

  /// A release found while another screen was open. The popup waits here for
  /// the home page to come back, so a check is never lost.
  AppUpdate? _pendingUpdate;

  /// Changes after an update that could not show yet because another screen
  /// was open. They show when the home page comes back.
  List<ChangelogEntry>? _pendingChangelog;

  /// True when the phone can open HEIC. The footer shows HEIC only then.
  bool _canDecodeHeif = false;

  /// The page scroll. Whole device pixel steps keep the text steady.
  final PixelScrollController _scroll = PixelScrollController();

  /// The tour reads this key to light up the action button.
  final GlobalKey _chooseKey = GlobalKey();
  GuideController? _guide;

  @override
  void initState() {
    super.initState();
    unawaited(_checkHeif());
    unawaited(_start());
    final restored = widget.restoredSession;
    if (restored != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_openRestored(restored));
      });
    }
  }

  /// Shows the changes of a new version first, then checks for the next
  /// release. Awaiting the popup keeps two dialogs from stacking on a phone
  /// that updated and still finds a newer release.
  Future<void> _start() async {
    await _maybeShowChangelog();
    unawaited(_checkForUpdate());
  }

  Future<void> _maybeShowChangelog() async {
    final entries = await ChangelogStore.pending();
    if (entries.isEmpty || !mounted) return;
    // Let the cold-start page leave before the sheet asks for attention.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      _pendingChangelog = entries;
      return;
    }
    await ChangelogStore.markSeen();
    if (!mounted) return;
    await showChangelogDialog(context, entries);
  }

  Future<void> _showPendingChangelog() async {
    final entries = _pendingChangelog;
    if (entries == null || !mounted) return;
    _pendingChangelog = null;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      _pendingChangelog = entries;
      return;
    }
    await ChangelogStore.markSeen();
    if (!mounted) return;
    await showChangelogDialog(context, entries);
  }

  /// Checks for a release once per run, a moment after the first screen shows.
  /// A failed check stays quiet: the user did not ask for it.
  Future<void> _checkForUpdate() async {
    if (!Platform.isAndroid || AppUpdater.prompted) return;
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (!mounted || AppUpdater.prompted) return;
    try {
      final update = await const AppUpdater().check();
      if (!mounted || update == null || AppUpdater.prompted) return;
      await _offerUpdate(update);
    } on Object {
      // No network, or no release yet: say nothing on this screen.
    }
  }

  /// Shows the update popup on the home page. If the user already moved to
  /// another screen, the popup waits for the return instead of being lost.
  Future<void> _offerUpdate(AppUpdate update) async {
    if (!mounted) return;
    if (AppUpdater.prompted) {
      _pendingUpdate = null;
      return;
    }
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      _pendingUpdate = update;
      return;
    }
    _pendingUpdate = null;
    AppUpdater.prompted = true;
    await showUpdatePrompt(context, update);
  }

  /// Shows an update that arrived while another screen was open.
  Future<void> _showPendingUpdate() async {
    final update = _pendingUpdate;
    if (update == null || !mounted) return;
    if (AppUpdater.prompted) {
      _pendingUpdate = null;
      return;
    }
    await _offerUpdate(update);
  }

  Future<void> _checkHeif() async {
    final supported = await const HeifSupport().canDecode();
    if (!mounted) return;
    setState(() => _canDecodeHeif = supported);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _guide = GuideScope.maybeOf(context);
  }

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..forward();

  late final Animation<double> _type = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.78, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _action = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.22, 1, curve: Curves.easeOutCubic),
  );

  /// The page gutter. One value for every edge, so the action and the type
  /// share the same line down the page.
  static const _gutter = 24.0;

  @override
  void dispose() {
    _scroll.dispose();
    _entrance.dispose();
    super.dispose();
  }

  /// Opens the saved unsaved session from the last run.
  Future<void> _openRestored(EditorSession session) async {
    await Navigator.of(context)
        .push(appRoute((context) => EditorScreen.restore(session)));
    if (!mounted) return;
    await _showPendingChangelog();
    await _showPendingUpdate();
  }

  Future<void> _choosePhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await const PhotoImporter().pickFromGallery();
      if (!mounted || path == null) return;
      _guide?.tapped('choose-photo');
      await Navigator.of(context)
          .push(appRoute((context) => EditorScreen(photoPath: path)));
      await _showPendingChangelog();
      await _showPendingUpdate();
    } on PhotoImportException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openSettings() async {
    await Navigator.of(context)
        .push(appRoute((context) => const SettingsScreen()));
    await _showPendingChangelog();
    await _showPendingUpdate();
  }

  Future<void> _openStrip() async {
    await Navigator.of(context)
        .push(appRoute((context) => const StripScreen()));
    await _showPendingChangelog();
    await _showPendingUpdate();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final landscape =
                        constraints.maxWidth > constraints.maxHeight &&
                        constraints.maxWidth >= 560;
                    return landscape
                        ? _landscape(constraints)
                        : _portrait(
                            constraints,
                            dense: constraints.maxHeight < 660,
                          );
                  },
                ),
              ),
            ),
          ),
          if (_guide != null)
            GuideOverlay(
              guide: _guide!,
              screen: GuideScreen.home,
              targets: {'home-choose': _chooseKey},
            ),
        ],
      ),
    );
  }

  /// One column. The type starts at the top and the action sits at the foot of
  /// the page, so the thumb reaches it without a stretch. The page fills the
  /// screen when the window has room, and scrolls when it does not.
  Widget _portrait(BoxConstraints constraints, {required bool dense}) {
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(_gutter, 8, _gutter, 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, constraints.maxHeight - 32),
        ),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              SizedBox(height: dense ? 18 : 30),
              _intro(dense: dense),
              const Spacer(),
              _fade(_reads(dense: dense)),
              SizedBox(height: dense ? 22 : 32),
              _button(),
              const SizedBox(height: 8),
              _removeData(),
              const SizedBox(height: 10),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }

  /// Two columns that fill the width. The type and the second tool sit on the
  /// left; the file list, the action and the info line take the right column,
  /// so the page needs no scroll on a phone held sideways. The type shrinks
  /// with the height so it never clips.
  Widget _landscape(BoxConstraints constraints) {
    final stacked = constraints.maxWidth < 760 || constraints.maxHeight < 300;
    final gutter = constraints.maxWidth >= 1000 ? 48.0 : 32.0;
    // The headline fills the column it sits in, and the body follows it. Both
    // shrink with the window height, so a phone held sideways keeps the same
    // poster scale as the upright page and never clips the foot of the column.
    final columnWidth = (constraints.maxWidth - gutter * 2 - 44) / 2;
    final titleSize = math.min(
      (constraints.maxHeight * 0.12).clamp(28.0, 52.0),
      (columnWidth * 0.115).clamp(26.0, 52.0),
    );
    final bodySize = (titleSize * 0.36).clamp(12.5, 16.5);
    final intro = _intro(
      dense: true,
      compact: stacked,
      titleSize: stacked ? null : titleSize,
      bodySize: stacked ? null : bodySize,
      maxWidth: 560,
    );
    final reads = _reads(dense: true, compact: stacked, width: 440);

    if (stacked) {
      return SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(gutter, 6, gutter, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 8),
            intro,
            const SizedBox(height: 16),
            _fade(reads),
            const SizedBox(height: 20),
            _button(),
            const SizedBox(height: 8),
            _removeData(),
            const SizedBox(height: 10),
            _footer(),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          const SizedBox(height: 2),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // The type is measured at the column width and shrinks
                      // as one block only when the window is too short for
                      // it. A long name, a large system font or a short
                      // landscape phone then never clips the words.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SizedBox(width: columnWidth, child: intro),
                        ),
                      ),
                      // The right column has no room for a third block on a
                      // short screen, so the second tool sits under the type.
                      const SizedBox(height: 12),
                      _removeData(),
                    ],
                  ),
                ),
                const SizedBox(width: 44),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _fade(reads),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _button(),
                          const SizedBox(height: 10),
                          _footer(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return PaddedFadeTransition(
      opacity: _type,
      child: Row(
        children: [
          const Wordmark(),
          const Spacer(),
          IconAction(
            icon: Icons.settings_rounded,
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
    );
  }

  /// The type block: one display line with an italic word, and a single
  /// paragraph. It starts the page; there is no label above it.
  Widget _intro({
    required bool dense,
    bool compact = false,
    double? titleSize,
    double? bodySize,
    double maxWidth = 430,
  }) {
    final palette = context.palette;
    final size =
        titleSize ??
        (compact ? 25.0 : (dense ? 30.0 : AppText.display.fontSize!));
    final textSize = bodySize ?? (compact ? 13.0 : (dense ? 14.5 : 15.0));
    final italic = AppText.display.copyWith(fontStyle: FontStyle.italic);
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.05),
        end: Offset.zero,
      ).animate(_type),
      child: PaddedFadeTransition(
        opacity: _type,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                style: AppText.display.copyWith(
                  color: palette.ink,
                  fontSize: size,
                  letterSpacing: dense ? -1.0 : AppText.display.letterSpacing,
                ),
                children: [
                  const TextSpan(text: 'Put the '),
                  TextSpan(
                    text: 'story',
                    style: italic.copyWith(fontSize: size),
                  ),
                  const TextSpan(text: '\nbehind the\nphoto.'),
                ],
              ),
            ),
            SizedBox(height: compact ? 10 : (dense ? 14 : 20)),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Text(
                'Choose a photo. EXIFolio sets it in a paper margin, ready to '
                'post.',
                style: AppText.body.copyWith(
                  color: palette.inkSoft,
                  fontSize: textSize,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What the frame takes from the file. Five short rows, set like a print
  /// colophon: they answer the question the headline asks.
  Widget _reads({
    required bool dense,
    bool compact = false,
    double width = 460,
  }) {
    final palette = context.palette;
    const rows = [
      ('Camera', 'Make and model'),
      ('Lens', 'The glass on the camera'),
      ('Exposure', 'Focal length, aperture, shutter, ISO'),
      ('Date', 'The time it was taken'),
      ('Place', 'GPS, or a name you type'),
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'FROM THE FILE',
            style: AppText.micro.copyWith(color: palette.inkSoft),
          ),
          SizedBox(height: compact ? 4 : (dense ? 6 : 10)),
          for (final (label, value) in rows)
            Padding(
              padding: EdgeInsets.only(top: compact ? 2 : (dense ? 3 : 9)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: compact ? 66 : (dense ? 70 : 74),
                    child: Text(
                      label.toUpperCase(),
                      style: AppText.micro.copyWith(color: palette.inkSoft),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      value,
                      style: AppText.value.copyWith(
                        color: palette.ink,
                        fontSize: compact ? 12 : (dense ? 13 : 13.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _button() {
    // The button paints a full pill, so the fade layer already has a box
    // larger than its label.
    return FadeTransition(
      opacity: _action,
      child: SizedBox(
        key: _chooseKey,
        width: double.infinity,
        child: PrimaryButton(
          label: 'Choose a photo',
          onPressed: _choosePhoto,
          busy: _picking,
          busyLabel: 'Opening',
        ),
      ),
    );
  }

  /// The second tool: a quiet action under the frame button, or under the
  /// headline when the landscape columns leave no room on the right.
  Widget _removeData() {
    // The text action paints a full soft pill, so the fade layer already has a
    // box larger than its label.
    return FadeTransition(
      opacity: _action,
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextAction(label: 'Remove photo data', onPressed: _openStrip),
      ),
    );
  }

  String get _formats => _canDecodeHeif
      ? 'JPG · PNG · GIF · HEIC · WEBP'
      : 'JPG · PNG · GIF · WEBP';

  /// The formats and the privacy line. One row under the action, on the same
  /// gutter, so it reads as the foot of the page.
  Widget _footer() {
    final palette = context.palette;
    final style = AppText.micro.copyWith(color: palette.inkSoft);
    return PaddedFadeTransition(
      opacity: _action,
      child: Row(
        children: [
          Expanded(
            child: Text(
              _formats,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          const SizedBox(width: 12),
          Text('ON DEVICE', style: style),
        ],
      ),
    );
  }

  Widget _fade(Widget child) {
    return PaddedFadeTransition(opacity: _action, child: child);
  }
}
