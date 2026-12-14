import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Softens the edge of a scroll area while more content lies past it.
///
/// The fade is made of paper, so it hides the cut edge of the content instead
/// of showing a hard line. Its depth follows the scroll and grows to [extent]
/// as the content moves. The band starts at full paper at the screen edge and
/// thins out over a smooth curve, so no hard edge and no thin line can show at
/// the top or the bottom. A short list keeps clean edges. An optional chevron
/// shows that another direction holds more.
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
  /// The depth of each band, in logical pixels.
  double _lead = 0;
  double _trail = 0;

  ScrollMetrics? _latest;
  bool _scheduled = false;

  void _read(ScrollMetrics metrics) {
    // A list inside this area can scroll on the other axis. It must not hide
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final vertical = widget.axis == Axis.vertical;
    final extent = widget.extent <= 0 ? 1.0 : widget.extent;
    final lead = _lead;
    final trail = _trail;

    // A band that started at one pixel drew as a thin line over the content
    // until the scroll grew. The band now opens at [minDepth] and grows to
    // [extent], so it always reads as a fade.
    const minDepth = 8.0;
    final leadDepth = lead <= 0.5 ? 0.0 : math.min(extent, math.max(lead, minDepth));
    final trailDepth = trail <= 0.5
        ? 0.0
        : math.min(extent, math.max(trail, minDepth));

    Widget band({required bool leading}) {
      final solid = palette.paper;
      // A smooth curve from full paper at the screen edge to nothing at the
      // inner edge. A solid head with a straight fade below it left a kink
      // that showed as a line over a dark page.
      const alphas = [1.0, 0.82, 0.62, 0.44, 0.27, 0.12, 0.0];
      const stops = [0.0, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0];
      final ramp = [
        for (final alpha in alphas) solid.withValues(alpha: alpha),
      ];
      final colors = leading ? ramp : ramp.reversed.toList();
      return IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: colors,
              stops: stops,
            ),
          ),
        ),
      );
    }

    return NotificationListener<Notification>(
      onNotification: _onNotification,
      child: Stack(
        children: [
          // Not positioned, so the area takes the height of its content and a
          // short page needs no empty paper under it.
          widget.child,
          if (leadDepth > 0)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: leadDepth,
                child: band(leading: true),
              )
            else
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: leadDepth,
                child: band(leading: true),
              ),
          if (trailDepth > 0)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: trailDepth,
                child: band(leading: false),
              )
            else
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: trailDepth,
                child: band(leading: false),
              ),
          if (widget.trailingHint)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 24,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: trail > 1 ? 1 : 0,
                  child: Center(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: palette.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
