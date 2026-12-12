import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/photo_importer.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/app_route.dart';
import '../widgets/primary_button.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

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
    duration: const Duration(milliseconds: 680),
  )..forward();

  late final Animation<double> _type = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.8, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _action = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.25, 1, curve: Curves.easeOutCubic),
  );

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
            final wide =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxWidth >= 600;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: wide ? _wide(constraints) : _portrait(constraints),
              ),
            );
          },
        ),
      ),
    );
  }

  /// One column: the wordmark, the headline, what the app reads, then the
  /// action at thumb height. The single gap above the action keeps the page
  /// calm without a dead middle.
  Widget _portrait(BoxConstraints constraints) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, constraints.maxHeight - 28),
        ),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const Spacer(),
              _intro(),
              const SizedBox(height: 30),
              _fade(_reads()),
              const SizedBox(height: 24),
              _button(),
              const SizedBox(height: 16),
              _footer(),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  /// Two columns: the headline and the action on the left, the file list on
  /// the right. The page centres the pair when the window has room.
  Widget _wide(BoxConstraints constraints) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, constraints.maxHeight - 28),
        ),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _intro(),
                        const SizedBox(height: 28),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: _button(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48),
                  Expanded(flex: 3, child: _fade(_reads())),
                ],
              ),
              const Spacer(),
              _footer(),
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

  /// The type block: a small eyebrow, one display line with an italic word,
  /// and a single paragraph.
  Widget _intro() {
    final palette = context.palette;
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
            Text(
              'PHOTO FRAMES · NO. 01',
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                style: AppText.display.copyWith(color: palette.ink),
                children: [
                  const TextSpan(text: 'Put the '),
                  TextSpan(text: 'story', style: italic),
                  const TextSpan(text: '\nbehind the\nphoto.'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Text(
                'Choose a photo. Frames reads the file and sets it in a paper '
                'margin, ready to post.',
                style: AppText.body.copyWith(color: palette.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What the frame takes from the file. Three short rows, set like a print
  /// colophon: they answer the question the headline asks.
  Widget _reads() {
    final palette = context.palette;
    const rows = [
      ('Camera', 'Make and model'),
      ('Lens', 'The glass on the camera'),
      ('Exposure', 'Focal length, aperture, shutter, ISO'),
      ('Date', 'The time it was taken'),
      ('Place', 'GPS, or a name you type'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'FROM THE FILE',
          style: AppText.micro.copyWith(color: palette.inkSoft),
        ),
        const SizedBox(height: 10),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 74,
                  child: Text(
                    label.toUpperCase(),
                    style: AppText.micro.copyWith(color: palette.inkSoft),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value,
                    style: AppText.value.copyWith(color: palette.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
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
