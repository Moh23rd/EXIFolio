import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Softens the edge of a scroll area while more content lies past it.
///
/// The fade is made of paper, so it hides the cut edge of the content instead
/// of showing a hard line. Its depth follows the scroll: one pixel of scroll
/// gives a one pixel band, and the band grows to [extent] as the content
/// moves. The band always starts at full paper at the screen edge, so no
/// half-faded line can show at the top or the bottom, and nothing pops on or
/// off. A short list keeps clean edges. An optional chevron shows that another
/// direction holds more.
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
    final lead = _lead;
    final trail = _trail;

    Widget band({required bool leading}) {
      final solid = palette.paper;
      final clear = palette.paper.withValues(alpha: 0);
      // A solid head at the screen edge is what hides the cut line. Below it
      // the paper thins out over the rest of the band.
      final colors = leading ? [solid, solid, clear] : [clear, solid, solid];
      return IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: colors,
              stops: const [0.0, 0.36, 1.0],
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
          if (lead > 0.5)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: math.min(lead, widget.extent),
                child: band(leading: true),
              )
            else
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: math.min(lead, widget.extent),
                child: band(leading: true),
              ),
          if (trail > 0.5)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: math.min(trail, widget.extent),
                child: band(leading: false),
              )
            else
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: math.min(trail, widget.extent),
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
