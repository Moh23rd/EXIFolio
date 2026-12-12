import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/photo_importer.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/app_route.dart';
import '../widgets/primary_button.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

/// The first screen: the wordmark, one line of type, what the app reads from
/// the file, and the one action at thumb height near the bottom.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  bool _picking = false;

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
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await const PhotoImporter().pickFromGallery();
      if (!mounted || path == null) return;
      await Navigator.of(context)
          .push(appRoute((context) => EditorScreen(photoPath: path)));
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxWidth >= 560;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: landscape
                    ? _landscape(
                        constraints,
                        dense: constraints.maxHeight < 560,
                        compact: constraints.maxHeight < 380,
                      )
                    : _portrait(
                        constraints,
                        dense: constraints.maxHeight < 660,
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// One column. The type starts at the top and the action sits at the foot of
  /// the page, so the thumb reaches it without a stretch. The page fills the
  /// screen when the window has room, and scrolls when it does not.
  Widget _portrait(BoxConstraints constraints, {required bool dense}) {
    return SingleChildScrollView(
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
              const SizedBox(height: 14),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }

  /// Two columns. The type and the file list keep the left; the action and the
  /// info line sit at the foot of the right, so the page needs no scroll on a
  /// phone held sideways. The type is smaller when the height is short.
  Widget _landscape(
    BoxConstraints constraints, {
    required bool dense,
    required bool compact,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(28, compact ? 4 : 6, 28, compact ? 12 : 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, constraints.maxHeight - 22),
        ),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 8),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _intro(dense: true, compact: compact),
                          SizedBox(height: compact ? 8 : (dense ? 12 : 18)),
                          _fade(
                            _reads(
                              dense: true,
                              compact: compact,
                              width: 620,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _button(),
                          const SizedBox(height: 12),
                          _footer(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final palette = context.palette;
    return FadeTransition(
      opacity: _type,
      child: Row(
        children: [
          Text(
            'Frames',
            style: AppText.wordmark.copyWith(color: palette.ink),
          ),
          const Spacer(),
          IconAction(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
    );
  }

  /// The type block: one display line with an italic word, and a single
  /// paragraph. It starts the page; there is no label above it.
  Widget _intro({required bool dense, bool compact = false}) {
    final palette = context.palette;
    final size = compact
        ? 25.0
        : (dense ? 30.0 : AppText.display.fontSize!);
    final bodySize = compact ? 13.0 : (dense ? 14.5 : 15.0);
    final italic = AppText.display.copyWith(fontStyle: FontStyle.italic);
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.05),
        end: Offset.zero,
      ).animate(_type),
      child: FadeTransition(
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
                  TextSpan(text: 'story', style: italic.copyWith(fontSize: size)),
                  const TextSpan(text: '\nbehind the\nphoto.'),
                ],
              ),
            ),
            SizedBox(height: compact ? 10 : (dense ? 14 : 20)),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: compact ? 600 : (dense ? 560 : 430),
              ),
              child: Text(
                'Choose a photo. Frames reads the file and sets it in a paper '
                'margin, ready to post.',
                style: AppText.body.copyWith(
                  color: palette.inkSoft,
                  fontSize: bodySize,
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
    return FadeTransition(
      opacity: _action,
      child: SizedBox(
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

  /// The formats and the privacy line. One row under the action, on the same
  /// gutter, so it reads as the foot of the page.
  Widget _footer() {
    final palette = context.palette;
    final style = AppText.micro.copyWith(color: palette.inkSoft);
    return FadeTransition(
      opacity: _action,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'JPG · PNG · HEIC · WEBP',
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
    return FadeTransition(opacity: _action, child: child);
  }
}
