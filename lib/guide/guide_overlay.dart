import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'guide_controller.dart';

/// The first-run tour over the live app.
///
/// It dims the page, lights up one control, and puts a short card beside it.
/// The dim is four blocks around the lit control, so a tap inside the light
/// reaches the app and moves the tour on. Away from it, the taps stop on the
/// dim and change nothing.
class GuideOverlay extends StatefulWidget {
  const GuideOverlay({
    super.key,
    required this.guide,
    required this.screen,
    required this.targets,
  });

  final GuideController guide;
  final GuideScreen screen;

  /// The control each step lights up, by the id on the step.
  final Map<String, GlobalKey> targets;

  @override
  State<GuideOverlay> createState() => _GuideOverlayState();
}

class _GuideOverlayState extends State<GuideOverlay>
    with WidgetsBindingObserver {
  final GlobalKey _overlay = GlobalKey();
  Rect? _hole;
  String? _measuredStep;
  Timer? _retry;
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.guide.addListener(_onChange);
    _measureSoon();
  }

  @override
  void didUpdateWidget(covariant GuideOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.guide, widget.guide)) {
      oldWidget.guide.removeListener(_onChange);
      widget.guide.addListener(_onChange);
    }
    _measureSoon();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.guide.removeListener(_onChange);
    _retry?.cancel();
    super.dispose();
  }

  @override
  void didChangeMetrics() => _measureSoon();

  void _onChange() {
    _attempts = 0;
    _measureSoon();
  }

  void _measureSoon() {
    _retry?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
    });
  }

  void _measure() {
    final step = widget.guide.current;
    if (!widget.guide.isActive ||
        step == null ||
        step.screen != widget.screen) {
      if (_hole != null) setState(() => _hole = null);
      _measuredStep = null;
      return;
    }
    final target = widget.targets[step.target];
    final box = target?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      // The screen may still be loading, as the editor does after a photo is
      // picked. Show nothing until the control is on screen, and keep trying:
      // a tour over a spinner helps no one.
      _measuredStep = null;
      if (_attempts < 80) {
        _attempts++;
        _retry = Timer(const Duration(milliseconds: 120), () {
          if (mounted) _measure();
        });
      }
      if (_hole != null) setState(() => _hole = null);
      return;
    }
    _attempts = 0;
    // The overlay fills the page, so screen coordinates are its coordinates.
    final topLeft = box.localToGlobal(Offset.zero);
    final screen = MediaQuery.sizeOf(context);
    final raw = topLeft & box.size;
    final hole = Rect.fromLTRB(
      raw.left - 7,
      raw.top - 7,
      raw.right + 7,
      raw.bottom + 7,
    ).intersect(Offset.zero & screen);
    if (hole.width < 8 || hole.height < 8) return;
    if (_measuredStep == step.id &&
        _hole != null &&
        (_hole!.top - hole.top).abs() < 0.5 &&
        (_hole!.left - hole.left).abs() < 0.5 &&
        (_hole!.width - hole.width).abs() < 0.5 &&
        (_hole!.height - hole.height).abs() < 0.5) {
      return;
    }
    _measuredStep = step.id;
    setState(() => _hole = hole);
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final step = guide.current;
    final show = guide.isActive && step != null && step.screen == widget.screen;
    final hole = _hole;
    if (!show || hole == null) {
      return KeyedSubtree(key: _overlay, child: const SizedBox.shrink());
    }
    final palette = context.palette;
    final screen = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    const ring = 1.5;

    // The four dimmed blocks slide from one target to the next, so the light
    // moves with the tour.
    final scrim = palette.ink.withValues(alpha: 0.55);
    final litLeft = math.max(0.0, hole.left - ring);
    final litTop = math.max(0.0, hole.top - ring);
    final litRight = math.min(screen.width, hole.right + ring);
    final litBottom = math.min(screen.height, hole.bottom + ring);
    final blocks = <Widget>[
      _ScrimBlock(
        left: 0,
        top: 0,
        width: screen.width,
        height: litTop,
        color: Colors.transparent,
      ),
      _ScrimBlock(
        left: 0,
        top: litBottom,
        width: screen.width,
        height: math.max(0, screen.height - litBottom),
        color: Colors.transparent,
      ),
      _ScrimBlock(
        left: 0,
        top: litTop,
        width: litLeft,
        height: math.max(0, litBottom - litTop),
        color: Colors.transparent,
      ),
      _ScrimBlock(
        left: litRight,
        top: litTop,
        width: math.max(0, screen.width - litRight),
        height: math.max(0, litBottom - litTop),
        color: Colors.transparent,
      ),
    ];

    // One dim with a rounded window, not four square blocks: the light around
    // a control follows the same curve as the rest of the app, and no sharp
    // corner is left at the cut edge.
    final lit = RRect.fromRectAndRadius(
      Rect.fromLTRB(litLeft, litTop, litRight, litBottom),
      const Radius.circular(20),
    );

    // The card goes under the light when the page has room, and above it when
    // it does not. The delegate measures the card, so the words never cover the
    // control they talk about.
    final width = math.min(340.0, screen.width - 28);

    return Stack(
      key: _overlay,
      children: [
        ...blocks,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _HoleScrim(hole: lit, color: scrim),
            ),
          ),
        ),
        _ScrimBlock(
          key: const Key('guide-hole'),
          left: hole.left - ring,
          top: hole.top - ring,
          width: hole.width + ring * 2,
          height: hole.height + ring * 2,
          radius: 20,
          color: palette.paper.withValues(alpha: 0.9),
          filled: false,
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _CardPlacement(hole: hole, padding: pad, width: width),
            child: KeyedSubtree(
              key: const Key('guide-card'),
              child: _GuideCard(
                key: ValueKey(step.id),
                step: step,
                number: guide.stepNumber,
                count: guide.stepCount,
                onNext: guide.next,
                onSkip: guide.skip,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The dim over the page, with a rounded window for the lit control.
class _HoleScrim extends CustomPainter {
  const _HoleScrim({required this.hole, required this.color});

  final RRect hole;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Path()..addRect(Offset.zero & size);
    final lit = Path()..addRRect(hole);
    canvas.drawPath(
      Path.combine(PathOperation.difference, page, lit),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_HoleScrim oldDelegate) =>
      oldDelegate.hole != hole || oldDelegate.color != color;
}

/// A plain touch-blocking fill.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ColoredBox(color: color),
    );
  }
}

/// One dimmed block that slides to its new edge when the step changes, or the
/// paper ring around the lit control when [filled] is false.
class _ScrimBlock extends StatelessWidget {
  const _ScrimBlock({
    super.key,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.color,
    this.radius = 0,
    this.filled = true,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final Color color;
  final double radius;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      left: left,
      top: top,
      width: math.max(0, width),
      height: math.max(0, height),
      child: filled
          ? _Scrim(color: color)
          : IgnorePointer(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(radius),
                    side: BorderSide(color: color, width: 1.5),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Puts the card on the side of the light that has room for it, using the
/// card's real height. It never places the card over the hole.
class _CardPlacement extends SingleChildLayoutDelegate {
  _CardPlacement({
    required this.hole,
    required this.padding,
    required this.width,
  });

  final Rect hole;
  final EdgeInsets padding;
  final double width;

  static const _gap = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(minWidth: width, maxWidth: width);
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final topLimit = padding.top + 12;
    final bottomLimit = size.height - padding.bottom - 12;
    final below = hole.bottom + _gap;
    final above = hole.top - _gap - child.height;
    final roomBelow = bottomLimit - below;
    final roomAbove = above - topLimit;
    var top = below;
    if (roomBelow < child.height) {
      top = roomAbove >= child.height
          ? above
          : (roomBelow >= roomAbove ? below : above);
    }
    top = top.clamp(topLimit, math.max(topLimit, bottomLimit - child.height));
    return Offset((size.width - width) / 2, top);
  }

  @override
  bool shouldRelayout(covariant _CardPlacement old) {
    return old.hole != hole || old.padding != padding || old.width != width;
  }
}

/// The words of one step, on an ink card.
class _GuideCard extends StatelessWidget {
  const _GuideCard({
    super.key,
    required this.step,
    required this.number,
    required this.count,
    required this.onNext,
    required this.onSkip,
  });

  final GuideStep step;
  final int number;
  final int count;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    // The card is the opposite of the page: ink fill, paper type.
    final fill = palette.ink;
    final type = palette.paper;
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
        decoration: ShapeDecoration(
          color: fill,
          shape: corners.shape(18),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'STEP $number OF $count',
                  style: AppText.micro.copyWith(
                    color: type.withValues(alpha: 0.6),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSkip,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Skip',
                          style: AppText.value.copyWith(
                            color: type.withValues(alpha: 0.75),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              step.title,
              style: AppText.title.copyWith(
                color: type,
                fontSize: 21,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              step.body,
              style: AppText.note.copyWith(
                color: type.withValues(alpha: 0.72),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    step.action == null
                        ? 'Read this, then tap Next.'
                        : 'Do it on the page, or tap Next.',
                    style: AppText.value.copyWith(
                      color: type.withValues(alpha: 0.5),
                      fontSize: 10.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _GuideButton(
                  label: number == count ? 'Done' : 'Next',
                  onTap: number == count ? onSkip : onNext,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideButton extends StatelessWidget {
  const _GuideButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: palette.paper,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppText.button.copyWith(color: palette.ink, fontSize: 10),
        ),
      ),
    );
  }
}
