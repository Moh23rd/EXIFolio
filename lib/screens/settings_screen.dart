import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../guide/guide_controller.dart';
import '../profile/maker_photos.dart';
import '../profile/maker_profile.dart';
import '../services/app_updater.dart';
import '../settings/settings_controller.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/maker_grain.dart';
import '../widgets/maker_pill.dart';
import '../widgets/page_scroll.dart';
import '../widgets/pressable.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';
import '../widgets/update_prompt.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _aboutOpen = false;
  bool _checkingUpdate = false;

  /// The pull of the maker door, shared with the grain above the page.
  final ValueNotifier<double> _pull = ValueNotifier(0);
  bool _makerOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_warmMaker());
  }

  /// Reads the maker photo list and decodes its first photos while the user is
  /// still on this page, so the maker page opens on the real photo and never
  /// shows a bundled one for a moment. A failed read stays quiet: the maker
  /// page falls back to the app photos on its own.
  Future<void> _warmMaker() async {
    var links = await MakerPhotos.cached();
    if (links.isEmpty) links = await MakerPhotos.load();
    if (links.isEmpty) return;
    for (final link in links.take(2)) {
      if (!mounted) return;
      if (!link.startsWith('https:')) continue;
      await precacheImage(NetworkImage(link), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  /// Opens the page that the door leads to. The grain stays up while the page
  /// rises over it, so the settings page is never seen bare. The rise of the
  /// page itself lets the grain go, so the two moves stay in step on any speed.
  Future<void> _openMaker() async {
    if (_makerOpen) return;
    _makerOpen = true;
    final route = makerRoute();
    final rise = route.animation;
    final from = _pull.value;
    void follow() {
      _pull.value = from * (1 - Curves.easeInOutCubic.transform(rise!.value));
    }

    rise?.addListener(follow);
    await Navigator.of(context).push(route);
    rise?.removeListener(follow);
    if (!mounted) return;
    _makerOpen = false;
    _pull.value = 0;
  }

  Future<void> _checkForUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final update = await const AppUpdater().check();
      if (!mounted) return;
      if (update == null) {
        _message('EXIFolio is up to date.');
        return;
      }
      AppUpdater.prompted = true;
      await showUpdatePrompt(context, update);
    } on Object {
      if (mounted) _message('Could not check for updates. Try again later.');
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                const ScreenBar(title: 'Settings'),
                Expanded(
                  child: PageScroll(
                    maxWidth: 620,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                    children: [
                      Row(
                        children: [
                          const Expanded(child: _Caption('Appearance')),
                          _ThemeSwitch(
                            mode: settings.themeMode,
                            onChanged: settings.setThemeMode,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          const Expanded(child: _Caption('Guide')),
                          TextAction(
                            label: 'Run the tour again',
                            onPressed: () {
                              GuideScope.maybeOf(context)?.replay();
                              Navigator.of(context).maybePop();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          const Expanded(child: _Caption('Updates')),
                          TextAction(
                            label: 'Check now',
                            busy: _checkingUpdate,
                            onPressed: _checkForUpdate,
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      _About(
                        open: _aboutOpen,
                        onToggle: () =>
                            setState(() => _aboutOpen = !_aboutOpen),
                      ),
                      const SizedBox(height: 64),
                      _MakerDoor(pull: _pull, onOpen: _openMaker),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // The grain sits over the whole page while the pill is pulled. It
          // takes no pointer, so the pull itself stays on the pill.
          Positioned.fill(
            child: IgnorePointer(
              child: MakerGrainLayer(
                intensity: _pull,
                ghost: MakerProfile.name,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The little door at the foot of the page: a quiet label and the pill.
class _MakerDoor extends StatelessWidget {
  const _MakerDoor({required this.pull, required this.onOpen});

  final ValueNotifier<double> pull;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      children: [
        ValueListenableBuilder<double>(
          valueListenable: pull,
          builder: (context, value, _) {
            final ready = value >= MakerPill.readyAt;
            final moving = value > 0.04;
            return Text(
              ready
                  ? 'LET GO'
                  : moving
                  ? 'PULL UP'
                  : 'A LITTLE SOMETHING',
              style: AppText.micro.copyWith(
                color: ready ? palette.ink : palette.inkSoft,
                letterSpacing: 2.4,
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        MakerPill(pull: pull, onOpen: onOpen),
      ],
    );
  }
}

/// A section name, at the same size as the About header. One scale for the
/// three sections, so the page reads as one list, not three styles.
class _Caption extends StatelessWidget {
  const _Caption(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    // A narrow phone has room for the label and the theme switch only when
    // the label shrinks a little. It stays on one line instead of wrapping.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: AppText.title.copyWith(
          color: context.palette.ink,
          fontSize: 20,
          letterSpacing: -0.4,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 58,
          child: Text(
            label.toUpperCase(),
            style: AppText.micro.copyWith(color: palette.inkSoft),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(value, style: AppText.value.copyWith(color: palette.ink)),
        ),
      ],
    );
  }
}

/// The About block: one tappable header, and the text under it when it is open.
/// It starts closed, so the page is short and needs no scrolling.
class _About extends StatelessWidget {
  const _About({required this.open, required this.onToggle});

  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          child: Pressable(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onToggle,
                customBorder: corners.shape(corners.tile),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'About',
                          style: AppText.title.copyWith(
                            color: palette.ink,
                            fontSize: 20,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        AppInfo.versionLabel,
                        style: AppText.value.copyWith(
                          color: palette.inkSoft,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: palette.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _AboutBody(),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _AboutBody extends StatelessWidget {
  const _AboutBody();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppInfo.name,
          style: AppText.title.copyWith(
            color: palette.ink,
            fontSize: 22,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          AppInfo.summary,
          style: AppText.note.copyWith(color: palette.inkSoft),
        ),
        const SizedBox(height: 12),
        Text(
          AppInfo.privacy,
          style: AppText.note.copyWith(color: palette.inkSoft),
        ),
        const SizedBox(height: 22),
        const _InfoLine(label: 'Build', value: AppInfo.stack),
        const SizedBox(height: 12),
        const _InfoLine(label: 'Type', value: AppInfo.credits),
        const SizedBox(height: 26),
        Text(
          'MADE FOR PRINTS, NOT FEEDS',
          style: AppText.micro.copyWith(color: palette.inkSoft),
        ),
      ],
    );
  }
}

/// The brightness in one small pill: three icons, one thumb that slides.
/// It takes 44 points of height, so the page keeps the space for its content.
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  static const _options = <(ThemeMode, IconData, String)>[
    (ThemeMode.system, Icons.contrast_rounded, 'Auto'),
    (ThemeMode.light, Icons.light_mode_rounded, 'Light'),
    (ThemeMode.dark, Icons.dark_mode_rounded, 'Dark'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final found = _options.indexWhere((option) => option.$1 == mode);
    final selected = found < 0 ? 0 : found;
    const width = 168.0;
    const height = 44.0;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: palette.soft,
          shape: corners.shape(15),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cell = constraints.maxWidth / _options.length;
              return Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    alignment: Alignment(
                      _options.length == 1
                          ? 0
                          : -1 + selected * 2 / (_options.length - 1),
                      0,
                    ),
                    child: Container(
                      width: cell,
                      height: 40,
                      decoration: ShapeDecoration(
                        color: palette.ink,
                        shape: corners.shape(13),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var index = 0; index < _options.length; index++)
                        Semantics(
                          button: true,
                          selected: index == selected,
                          label: '${_options[index].$3} theme',
                          child: Tooltip(
                            message: '${_options[index].$3} theme',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onChanged(_options[index].$1),
                              child: SizedBox(
                                width: cell,
                                height: 40,
                                child: Center(
                                  child: TweenAnimationBuilder<Color?>(
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOut,
                                    tween: ColorTween(
                                      end: index == selected
                                          ? palette.paper
                                          : palette.inkSoft,
                                    ),
                                    builder: (context, color, child) => Icon(
                                      _options[index].$2,
                                      size: 19,
                                      color: color ?? palette.inkSoft,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
