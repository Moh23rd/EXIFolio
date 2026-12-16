import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../profile/maker_photos.dart';
import '../profile/maker_profile.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/maker_grain.dart';
import '../widgets/padded_fade.dart';
import '../widgets/pixel_scroll.dart';
import '../widgets/pressable.dart';
import '../widgets/primary_button.dart' show BackArrow, TextAction;
import '../widgets/scroll_fade.dart';

/// Opens the maker page like a sheet: it rises a little and fades in, so the
/// page feels opened and not cut to. The route is clear while it moves, so the
/// settings page stays under it for the length of the rise.
PageRouteBuilder<void> makerRoute() {
  return PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 680),
    reverseTransitionDuration: const Duration(milliseconds: 360),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const ProfileScreen(),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutQuint,
        reverseCurve: Curves.easeInCubic,
      );
      // The fade layer holds the whole page, and the paper fills all of it, so
      // its box is larger than any glyph: no ground is needed here.
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.055),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

/// The page behind the settings door: the maker, the words, the work and the
/// way to say hello.
///
/// The page is never still. A wash of grain crosses it on the way in, the hero
/// takes a slow parallax as the page moves, the strip of words travels, the
/// marker dot breathes, and each section rises once when it reaches the light.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final ScrollController _scroll = PixelScrollController();
  final ValueNotifier<double> _washEnergy = ValueNotifier(1);
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _workKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();
  final Set<int> _shown = {};
  bool _checkQueued = false;

  late final AnimationController _arrive;
  late final AnimationController _wash;
  late final Animation<double> _portraitIn;
  late final Animation<double> _wordsIn;
  late final Animation<double> _ruleIn;
  late final Animation<double> _metaIn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _arrive = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    _wash = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _wash.addListener(() {
      // The wash holds a moment, then lifts away. A square keeps the sheet up
      // at the start and drops it fast at the end of the rise.
      final left = 1 - _wash.value;
      _washEnergy.value = left * left;
    });
    _portraitIn = CurvedAnimation(
      parent: _arrive,
      curve: const Interval(0.08, 0.55, curve: Curves.easeOutCubic),
    );
    _wordsIn = CurvedAnimation(
      parent: _arrive,
      curve: const Interval(0.32, 0.72, curve: Curves.easeOutCubic),
    );
    _ruleIn = CurvedAnimation(
      parent: _arrive,
      curve: const Interval(0.42, 0.76, curve: Curves.easeOutCubic),
    );
    _metaIn = CurvedAnimation(
      parent: _arrive,
      curve: const Interval(0.48, 0.86, curve: Curves.easeOutCubic),
    );

    _scroll.addListener(_queueCheck);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSections());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll
      ..removeListener(_queueCheck)
      ..dispose();
    _arrive.dispose();
    _wash.dispose();
    _washEnergy.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() => _queueCheck();

  /// A scroll moves the boxes in the next layout, so the check waits for the
  /// frame. One check per frame is enough for three sections.
  void _queueCheck() {
    if (_checkQueued || !mounted) return;
    _checkQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkQueued = false;
      if (mounted) _checkSections();
    });
  }

  /// Shows a section the first time it comes near the light, then leaves it.
  void _checkSections() {
    if (!mounted) return;
    final height = MediaQuery.sizeOf(context).height;
    final keys = [_aboutKey, _workKey, _contactKey];
    var changed = false;
    for (var i = 0; i < keys.length; i++) {
      if (_shown.contains(i)) continue;
      final box = keys[i].currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top < height * 0.94) {
        _shown.add(i);
        changed = true;
      }
    }
    if (changed) setState(() {});
  }

  Future<void> _launch(String url) async {
    unawaited(HapticFeedback.selectionClick());
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      opened = false;
    }
    if (opened || !mounted) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Link copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.paper,
      body: Stack(
        children: [
          // A faint print texture under the type, so the page reads as paper.
          SafeArea(
            child: ScrollFade(
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 74, 24, 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _hero(),
                              const SizedBox(height: 46),
                              _reveal(0, key: _aboutKey, child: _about()),
                              const SizedBox(height: 46),
                              _ticker(),
                              const SizedBox(height: 46),
                              _reveal(1, key: _workKey, child: _work()),
                              const SizedBox(height: 50),
                              _reveal(2, key: _contactKey, child: _contact()),
                              const SizedBox(height: 44),
                              _footer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _topBar(),
          // The paper texture sits over the bar as well, so the bar and the
          // page keep one colour and no seam shows while the page scrolls.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotField(
                  color: palette.ink.withValues(alpha: 0.02),
                  count: 700,
                  seed: 11,
                  maxRadius: 0.8,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: MakerGrainLayer(intensity: _washEnergy, speed: 2.4),
            ),
          ),
        ],
      ),
    );
  }

  /// The portrait and the name, side by side when the window is wide and
  /// stacked when it is not.
  Widget _hero() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 620;
        final portrait = FadeTransition(
          opacity: _portraitIn,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.975, end: 1).animate(_portraitIn),
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: wide ? 300 : double.infinity,
              child: _Portrait(scroll: _scroll),
            ),
          ),
        );
        final words = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.09),
                end: Offset.zero,
              ).animate(_wordsIn),
              // The name fades through its own ink, not an Opacity layer: on
              // Android an opacity layer can cut a pixel off the top of the
              // glyphs while the name is still showing.
              child: AnimatedBuilder(
                animation: _wordsIn,
                builder: (context, _) {
                  final ink = context.palette.ink.withValues(
                    alpha: _wordsIn.value,
                  );
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          style: AppText.display.copyWith(
                            fontSize: wide ? 50 : 54,
                            letterSpacing: -2.2,
                            color: ink,
                          ),
                          children: [
                            const TextSpan(text: 'Moh'),
                            TextSpan(
                              text: '23rd',
                              style: AppText.display.copyWith(
                                fontSize: wide ? 50 : 54,
                                letterSpacing: -2.2,
                                fontStyle: FontStyle.italic,
                                color: ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            AnimatedBuilder(
              animation: _ruleIn,
              builder: (context, _) => Container(
                width: 78 * _ruleIn.value,
                height: 3,
                color: AppPalette.marker,
              ),
            ),
            const SizedBox(height: 18),
            AnimatedBuilder(
              animation: _metaIn,
              builder: (context, _) => Text(
                MakerProfile.tagline,
                style:
                    const TextStyle(
                      fontFamily: 'InstrumentSerif',
                      fontStyle: FontStyle.italic,
                      fontSize: 25,
                      height: 1.2,
                      color: AppPalette.marker,
                    ).copyWith(
                      color:
                          (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFFF0E24C)
                                  : context.palette.ink)
                              .withValues(alpha: _metaIn.value),
                    ),
              ),
            ),
          ],
        );

        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [portrait, const SizedBox(height: 28), words],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            portrait,
            const SizedBox(width: 40),
            Expanded(child: words),
          ],
        );
      },
    );
  }

  Widget _reveal(int index, {required Key key, required Widget child}) {
    final shown = _shown.contains(index);
    return KeyedSubtree(
      key: key,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: shown ? 1 : 0),
        duration: const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        child: child,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - value)),
            // The ground sits inside the slide, so it moves with the section
            // and the fade layer always has a box larger than the text.
            child: PaperGround(child: child!),
          ),
        ),
      ),
    );
  }

  Widget _about() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHead(number: '01', label: 'ABOUT'),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, paragraph) in MakerProfile.about.indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
                  child: Text(
                    paragraph,
                    style: AppText.body.copyWith(
                      fontSize: 16.5,
                      height: 1.6,
                      color: index == 1 ? palette.ink : palette.inkSoft,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _facts(),
      ],
    );
  }

  Widget _facts() {
    final palette = context.palette;
    final corners = context.corners;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: ShapeDecoration(
        color: palette.surface,
        shape: corners.shape(18, BorderSide(color: palette.hairline)),
      ),
      child: Column(
        children: [
          for (final (index, fact) in MakerProfile.facts.indexed) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Container(height: 1, color: palette.hairline),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 94,
                  child: Text(
                    fact.$1,
                    style: AppText.micro.copyWith(color: palette.inkSoft),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    fact.$2,
                    style: AppText.value.copyWith(color: palette.ink),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ticker() {
    final palette = context.palette;
    return Column(
      children: [
        Container(height: 1, color: palette.hairline),
        const SizedBox(height: 13),
        // The strip paints eight copies of the words to loop without a seam;
        // a screen reader hears the list once, not the copies.
        Semantics(
          label: 'Soccer, reading, making things, UI/UX',
          child: ExcludeSemantics(
            child: _Marquee(
              text: 'SOCCER  ·  READING  ·  MAKING THINGS  ·  UI/UX  ·  ',
              style: AppText.micro.copyWith(
                color: palette.inkSoft,
                letterSpacing: 2.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 13),
        Container(height: 1, color: palette.hairline),
      ],
    );
  }

  Widget _work() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHead(number: '02', label: 'SELECTED WORK'),
        const SizedBox(height: 6),
        for (var i = 0; i < MakerProfile.projects.length; i++)
          _ProjectRow(
            project: MakerProfile.projects[i],
            index: i + 1,
            onTap: () => _launch(MakerProfile.projects[i].url),
          ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: TextAction(
            label: 'All projects on GitHub',
            onPressed: () => _launch(MakerProfile.allProjects),
          ),
        ),
      ],
    );
  }

  Widget _contact() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHead(number: '03', label: 'SAY HELLO'),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            style: AppText.title.copyWith(
              fontSize: 31,
              letterSpacing: -0.9,
              color: palette.ink,
            ),
            children: [
              const TextSpan(text: 'Have a fun idea?\n'),
              TextSpan(
                text: 'Tell me.',
                style: TextStyle(
                  fontFamily: 'InstrumentSerif',
                  fontStyle: FontStyle.italic,
                  fontSize: 34,
                  height: 1.1,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _EmailButton(onTap: () => _launch('mailto:${MakerProfile.email}')),
        const SizedBox(height: 26),
        Container(height: 1, color: palette.hairline),
        for (final link in MakerProfile.links)
          _LinkRow(link: link, onTap: () => _launch(link.url)),
      ],
    );
  }

  Widget _footer() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 58, height: 3, color: AppPalette.marker),
        const SizedBox(height: 14),
        Text(
          'Built by ${MakerProfile.name}',
          style: AppText.valueStrong.copyWith(color: palette.ink),
        ),
        const SizedBox(height: 5),
        Text(
          'EXIFolio ${AppInfo.version} · 2026',
          style: AppText.micro.copyWith(color: palette.inkSoft),
        ),
      ],
    );
  }

  Widget _topBar() {
    final palette = context.palette;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _scroll,
          builder: (context, _) {
            final position = _scroll.positions.isEmpty
                ? null
                : _scroll.positions.first;
            final offset = position?.pixels ?? 0.0;
            final veil = (offset / 36).clamp(0.0, 1.0);
            final title = ((offset - 250) / 90).clamp(0.0, 1.0);
            return SizedBox(
              // The bar is solid for its full height, then fades over the last
              // twelve points. Text under it is covered, not seen through it.
              height: 104,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: veil,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              palette.paper,
                              palette.paper,
                              palette.paper.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.885, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                      child: Row(
                        children: [
                          const BackArrow(),
                          Expanded(
                            // The word glides up as the bar takes it in, and
                            // fades through its own ink, not an Opacity layer:
                            // on Android an opacity layer can cut the top of
                            // the glyphs while the word is still showing.
                            child: Transform.translate(
                              offset: Offset(0, 9 * (1 - title)),
                              child: Center(
                                child: Text(
                                  MakerProfile.name.toUpperCase(),
                                  style: AppText.micro.copyWith(
                                    color: palette.ink.withValues(
                                      alpha: title.clamp(0.0, 1.0),
                                    ),
                                    letterSpacing: 2.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The maker's photos in a print card. One photo fades into the next on its
/// own, so the card changes while the page is open. Each photo fills the card
/// and keeps its subject in frame; the monogram stands in on a bad file.
class _Portrait extends StatefulWidget {
  const _Portrait({required this.scroll});

  final ScrollController scroll;

  @override
  State<_Portrait> createState() => _PortraitState();
}

class _PortraitState extends State<_Portrait> {
  /// How long one photo stays before the next one fades in.
  static const _hold = Duration(seconds: 30);

  /// The length of the cross fade: long enough to read as a slow dissolve.
  static const _fade = Duration(milliseconds: 1400);

  Timer? _clock;
  int _index = 0;

  /// The photos on the card. The card starts on the list this run already
  /// knows, so it never opens on the bundled shots before the real ones. The
  /// files inside the app stand in only when no list has ever loaded.
  List<String> _photos = MakerPhotos.remembered.isNotEmpty
      ? MakerPhotos.remembered
      : MakerProfile.portraits;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(_hold, (_) => _advance());
    _readList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warmNext();
  }

  /// Takes the links from the list when it has any and they differ from the
  /// photos on the card. The same list changes nothing, so the first photo is
  /// not shown again. A new list waits until its first photo is decoded, so
  /// the card never drops to a bare sheet while the list takes over.
  Future<void> _readList() async {
    final links = await MakerPhotos.load();
    if (!mounted || links.isEmpty) return;
    if (listEquals(links, _photos)) {
      _warmNext();
      return;
    }
    await precacheImage(_imageFor(links.first), context, onError: (_, _) {});
    if (!mounted) return;
    setState(() {
      _photos = links;
      _index = 0;
    });
    _warmNext();
  }

  /// A link goes to the network, a name goes to the files in the app.
  ImageProvider _imageFor(String photo) =>
      photo.startsWith('https:') ? NetworkImage(photo) : AssetImage(photo);

  /// Decodes the next photo before its turn, so the fade always opens on a
  /// photo and never on an empty card.
  void _warmNext() {
    final next = _photos[(_index + 1) % _photos.length];
    // A link that cannot load yet must not raise an error; the card falls
    // back to its monogram for that turn.
    unawaited(precacheImage(_imageFor(next), context, onError: (_, _) {}));
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _advance() {
    if (!mounted) return;
    setState(() {
      _index = (_index + 1) % _photos.length;
    });
    _warmNext();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final photo = _photos[_index];
    return AnimatedBuilder(
      animation: widget.scroll,
      builder: (context, _) {
        // The first position is the page. Reading `.offset` trips an assert
        // while a route settles and a controller briefly holds two positions.
        final position = widget.scroll.positions.isEmpty
            ? null
            : widget.scroll.positions.first;
        final offset = position?.pixels ?? 0.0;
        return AspectRatio(
          aspectRatio: 4 / 5,
          child: LayoutBuilder(
            builder: (context, box) {
              // The photo is 14% larger than the card, which leaves 7% of the
              // card above it and below it. The parallax can use that room
              // and no more, so the soft card never shows at the photo's foot.
              final reach = box.maxHeight * 0.07;
              final shift = (offset * 0.12).clamp(0.0, reach);
              return Material(
                color: palette.soft,
                clipBehavior: Clip.antiAlias,
                shape: corners.shape(26, BorderSide(color: palette.hairline)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.translate(
                      offset: Offset(0, -shift),
                      child: Transform.scale(
                        scale: 1.14,
                        child: AnimatedSwitcher(
                          duration: _fade,
                          switchInCurve: Curves.easeInOutCubic,
                          switchOutCurve: Curves.easeInOutCubic,
                          layoutBuilder: (current, previous) => Stack(
                            fit: StackFit.expand,
                            children: [...previous, ?current],
                          ),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween<double>(
                                    begin: 1.05,
                                    end: 1,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: Image(
                            image: _imageFor(photo),
                            key: ValueKey(photo),
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            filterQuality: FilterQuality.medium,
                            semanticLabel: 'Portrait of ${MakerProfile.name}',
                            errorBuilder: (context, error, stack) =>
                                const ExcludeSemantics(child: _Monogram()),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      bottom: 14,
                      right: 14,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        // The plate repeats the name the photo already reads as;
                        // the screen reader skips it.
                        child: ExcludeSemantics(child: _Plate()),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _Monogram extends StatelessWidget {
  const _Monogram();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.soft, palette.surface],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 20,
            top: 19,
            child: Text(
              'PORTRAIT',
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
          ),
          Positioned(
            right: 21,
            top: 19,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: AppPalette.marker,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
                child: Text(
                  'M',
                  style: TextStyle(
                    fontFamily: 'InstrumentSerif',
                    fontStyle: FontStyle.italic,
                    fontSize: 340,
                    height: 0.82,
                    color: palette.ink,
                  ),
                ),
              ),
            ),
          ),
          CustomPaint(
            painter: _DotField(
              color: palette.ink.withValues(alpha: 0.05),
              count: 420,
              seed: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
      decoration: ShapeDecoration(
        color: palette.paper.withValues(alpha: 0.9),
        // A hairline keeps the plate an edge on a dark photo, where a black
        // plate on a black sky would otherwise read as loose text.
        shape: StadiumBorder(side: BorderSide(color: palette.hairline)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: AppPalette.marker,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            MakerProfile.name.toUpperCase(),
            style: AppText.micro.copyWith(
              color: palette.ink,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// A strip of small words that travels on its own. Two copies sit one loop
/// apart, so the reset at the end of the loop is invisible.
class _Marquee extends StatefulWidget {
  const _Marquee({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<_Marquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  )..repeat();

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final unit = painter.width + 32;
        return ClipRect(
          child: SizedBox(
            height: 16,
            child: AnimatedBuilder(
              animation: _run,
              builder: (context, _) {
                final dx = -_run.value * unit;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < 8; i++)
                      Positioned(
                        left: dx + i * unit,
                        top: 0,
                        child: Text(widget.text, style: widget.style),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({
    required this.project,
    required this.index,
    required this.onTap,
  });

  final MakerProject project;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: 'Open ${project.name} on GitHub',
      excludeSemantics: true,
      child: Pressable(
        scale: 0.99,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.hairline)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 36,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        index.toString().padLeft(2, '0'),
                        style: AppText.micro.copyWith(color: palette.inkSoft),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (project.now) ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppPalette.marker,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                            ],
                            Flexible(
                              child: Text(
                                project.name,
                                style: AppText.title.copyWith(
                                  fontSize: 23,
                                  color: palette.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          project.note,
                          style: AppText.note.copyWith(color: palette.inkSoft),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          project.kind,
                          style: AppText.micro.copyWith(
                            color: palette.inkSoft,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: ShapeDecoration(
                        shape: CircleBorder(
                          side: BorderSide(color: palette.hairline),
                        ),
                      ),
                      child: Icon(
                        Icons.north_east_rounded,
                        size: 17,
                        color: palette.ink,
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

class _EmailButton extends StatelessWidget {
  const _EmailButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: 'Send an email to Moh23rd',
      excludeSemantics: true,
      child: Pressable(
        child: Material(
          color: palette.ink,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: SizedBox(
              height: 58,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          MakerProfile.email.toUpperCase(),
                          style: AppText.button.copyWith(
                            color: palette.paper,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.north_east_rounded,
                      size: 18,
                      color: AppPalette.marker,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.link, required this.onTap});

  final MakerLink link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Semantics(
      button: true,
      label: 'Open ${link.label}, ${link.value}',
      excludeSemantics: true,
      child: Pressable(
        scale: 0.99,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.hairline)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: palette.soft,
                      shape: corners.shape(12),
                    ),
                    child: Text(
                      link.glyph,
                      style: AppText.micro.copyWith(
                        color: palette.ink,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          link.label,
                          style: AppText.valueStrong.copyWith(
                            color: palette.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          link.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro.copyWith(
                            color: palette.inkSoft,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.north_east_rounded,
                    size: 17,
                    color: palette.inkSoft,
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

class _SectionHead extends StatelessWidget {
  const _SectionHead({required this.number, required this.label});

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Text(number, style: AppText.micro.copyWith(color: palette.inkSoft)),
        const SizedBox(width: 12),
        Text(
          label,
          style: AppText.micro.copyWith(color: palette.ink, letterSpacing: 2.2),
        ),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: palette.hairline)),
      ],
    );
  }
}

/// A still dust of print. The page uses a wide, faint field; the portrait card
/// uses a tighter one. One painter for both keeps the texture in one place.
class _DotField extends CustomPainter {
  const _DotField({
    required this.color,
    required this.count,
    required this.seed,
    this.maxRadius = 1.1,
  });

  final Color color;
  final int count;
  final int seed;
  final double maxRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final x = makerHash(i * 3 + seed) * size.width;
      final y = makerHash(i * 3 + seed + 1) * size.height;
      final alpha = 0.25 + makerHash(i * 3 + seed + 2) * 0.75;
      final radius = 0.3 + makerHash(i * 3 + seed + 3) * maxRadius;
      paint.color = color.withValues(alpha: (color.a * alpha).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_DotField old) =>
      old.color != color ||
      old.count != count ||
      old.seed != seed ||
      old.maxRadius != maxRadius;
}
