import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/photo_importer.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/app_route.dart';
import '../widgets/pressable.dart';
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
    duration: const Duration(milliseconds: 620),
  )..forward();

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
    final palette = context.palette;
    final rise = CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxWidth >= 600;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: wide
                    ? _wide(rise, palette)
                    : _portrait(rise, palette, constraints),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _portrait(
    Animation<double> rise,
    AppPalette palette,
    BoxConstraints constraints,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 12, 16, 26),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, constraints.maxHeight - 38),
        ),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(rise, palette),
              const Spacer(flex: 3),
              _display(rise, palette),
              const SizedBox(height: 20),
              _body(rise, palette),
              const Spacer(flex: 2),
              _button(),
              const SizedBox(height: 16),
              _footer(rise, palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wide(Animation<double> rise, AppPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 26),
      child: Column(
        children: [
          _header(rise, palette),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 6,
                  child: Center(child: _display(rise, palette)),
                ),
                const SizedBox(width: 48),
                Expanded(
                  flex: 4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _body(rise, palette),
                      const SizedBox(height: 24),
                      _button(),
                      const SizedBox(height: 16),
                      _footer(rise, palette),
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

  Widget _header(Animation<double> rise, AppPalette palette) {
    return Row(
      children: [
        FadeTransition(
          opacity: rise,
          child: Text(
            'Frames',
            style: AppText.wordmark.copyWith(color: palette.ink),
          ),
        ),
        const Spacer(),
        Pressable(
          child: IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined, size: 20),
            color: palette.ink,
            tooltip: 'Settings',
          ),
        ),
      ],
    );
  }

  Widget _display(Animation<double> rise, AppPalette palette) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.06),
        end: Offset.zero,
      ).animate(rise),
      child: FadeTransition(
        opacity: rise,
        child: Text(
          'Put the story\nbehind the photo\nin the frame.',
          style: AppText.display.copyWith(color: palette.ink),
        ),
      ),
    );
  }

  Widget _body(Animation<double> rise, AppPalette palette) {
    return FadeTransition(
      opacity: rise,
      child: Text(
        'Choose a photo. Frames reads the camera, lens, settings, '
        'date and place, then sets them in a paper frame you can post.',
        style: AppText.body.copyWith(color: palette.inkSoft),
      ),
    );
  }

  Widget _button() {
    return SizedBox(
      width: double.infinity,
      child: PrimaryButton(
        label: 'Choose a photo',
        onPressed: _choosePhoto,
        busy: _picking,
        busyLabel: 'Opening',
      ),
    );
  }

  Widget _footer(Animation<double> rise, AppPalette palette) {
    return FadeTransition(
      opacity: rise,
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          Text(
            'JPG · PNG · HEIC · WEBP',
            style: AppText.label.copyWith(color: palette.inkSoft),
          ),
          Text(
            'STAYS ON YOUR PHONE',
            style: AppText.label.copyWith(color: palette.inkSoft),
          ),
        ],
      ),
    );
  }
}
