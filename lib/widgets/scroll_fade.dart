import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import 'padded_fade.dart';

/// Softens the edge of a scroll area while more content lies past it.
///
/// The content fades out itself, through a mask. Nothing is laid over the
/// content, so no second surface covers a page colour, leaves a seam at the
/// top edge, or draws a short line before the scroll grows. The fade is clear
/// at the edge and reaches full content after [extent]. A short list keeps cut
/// edges. An optional chevron shows that another direction holds more.
class ScrollFade extends StatefulWidget {
  const ScrollFade({
    super.key,
    required this.child,
    this.axis = Axis.vertical,
    this.extent = 22,
    this.trailingHint = false,
  });

  final Widget child;
  final Axis axis;

  /// The longest fade, in logical pixels.
  final double extent;

  /// Draws a small chevron on the trailing edge while more content remains.
  final bool trailingHint;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  /// The shortest fade, in logical pixels. A band that opened at one pixel
  /// looked like a line over the content; the fade now opens at this depth.
  static const _minDepth = 8.0;

  double _lead = 0;
  double _trail = 0;

  ScrollMetrics? _latest;
  bool _scheduled = false;

  void _read(ScrollMetrics metrics) {
    // A list inside this area can scroll on the other axis. It must not change
    // this fade.
    if (metrics.axis != widget.axis) return;
    _latest = metrics;
    if (_scheduled) return;
    _scheduled = true;
    // Metrics arrive during layout, so the rebuild waits for the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final metrics = _latest;
      var lead = 0.0;
      var trail = 0.0;
      if (metrics != null && metrics.maxScrollExtent > 0.5) {
        final extent = widget.extent <= 0 ? 1.0 : widget.extent;
        lead = metrics.pixels.clamp(0.0, extent);
        trail = (metrics.maxScrollExtent - metrics.pixels).clamp(0.0, extent);
      }
      if ((lead - _lead).abs() < 0.15 && (trail - _trail).abs() < 0.15) {
        return;
      }
      setState(() {
        _lead = lead;
        _trail = trail;
      });
    });
  }

  bool _onNotification(Notification notification) {
    if (notification is ScrollMetricsNotification) {
      _read(notification.metrics);
    } else if (notification is ScrollNotification) {
      _read(notification.metrics);
    }
    return false;
  }

  /// The depth of one edge: zero when the list ends there, otherwise between
  /// [_minDepth] and [extent].
  double _depth(double value, double extent) {
    if (value <= 0.5) return 0.0;
    return math.min(extent, math.max(value, _minDepth));
  }

  /// A clear edge that reaches full content after [lead] pixels, and fades out
  /// again over the last [trail] pixels.
  Shader _mask(Rect bounds, double lead, double trail, bool vertical) {
    const clear = Color(0x00FFFFFF);
    const solid = Color(0xFFFFFFFF);
    if (lead <= 0 && trail <= 0) {
      // A full mask leaves every pixel as it is. The mask stays in the tree
      // when the fade is off, so a list is never rebuilt and a focused text
      // field keeps the keyboard.
      return const LinearGradient(colors: [solid, solid]).createShader(bounds);
    }
    final size = vertical ? bounds.height : bounds.width;
    final leadStop = size <= 0 ? 0.0 : (lead / size).clamp(0.0, 1.0);
    final trailStop = size <= 0 ? 0.0 : (trail / size).clamp(0.0, 1.0);

    final colors = <Color>[];
    final stops = <double>[];
    if (leadStop > 0) {
      colors.add(clear);
      stops.add(0);
    }
    if (leadStop > 0 && trailStop > 0) {
      // Both edges fade. A tiny area clamps the middle, so the stops stay in
      // order and the two short ramps meet without a line.
      final middle = math.max(leadStop, 1 - trailStop);
      colors
        ..add(solid)
        ..add(solid)
        ..add(clear);
      stops
        ..add(leadStop)
        ..add(middle)
        ..add(1);
    } else if (leadStop > 0) {
      colors.add(solid);
      stops.add(leadStop);
    } else {
      colors
        ..add(solid)
        ..add(clear);
      stops
        ..add(1 - trailStop)
        ..add(1);
    }

    return LinearGradient(
      begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
      end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
      colors: colors,
      stops: stops,
    ).createShader(bounds);
  }

  @override
  Widget build(BuildContext context) {
    final vertical = widget.axis == Axis.vertical;
    final extent = widget.extent <= 0 ? 1.0 : widget.extent;
    final lead = _depth(_lead, extent);
    final trail = _depth(_trail, extent);

    // The mask always wraps the child. Adding or removing it when the fade
    // starts or stops would replace the child subtree, which drops focus from
    // a text field and closes the keyboard. A scrollable list needs some fade
    // at every scroll position, so this adds a layer only to pages that fit.
    Widget content = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => _mask(bounds, lead, trail, vertical),
      child: widget.child,
    );
    content = NotificationListener<Notification>(
      onNotification: _onNotification,
      child: content,
    );
    if (!widget.trailingHint) return content;

    final palette = context.palette;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        content,
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 24,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: _trail > 1 ? 1 : 0,
              child: Center(
                // The chevron is an icon glyph with no filled box, so its fade
                // layer needs the ground too.
                child: PaperGround(
                  outset: 2,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: palette.inkSoft,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
