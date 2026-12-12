import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Softens the edge of a scroll area while more content lies past it.
///
/// A scroll view that is cut off at a hard edge looks like a mistake. This
/// fades the content into the page instead. The fade follows the scroll
/// position: it grows as the content moves and is fully shown after one
/// [extent], so it never jumps on or off. A short list keeps clean edges. An
/// optional chevron shows that another direction holds more.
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

  /// The length of the fade, in logical pixels.
  final double extent;

  /// Draws a small chevron on the trailing edge while more content remains.
  final bool trailingHint;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  /// How much of the leading and the trailing edge is faded, from 0 to 1.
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
        lead = (metrics.pixels / extent).clamp(0.0, 1.0);
        trail = ((metrics.maxScrollExtent - metrics.pixels) / extent).clamp(
          0.0,
          1.0,
        );
      }
      if ((lead - _lead).abs() < 0.004 && (trail - _trail).abs() < 0.004) {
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

    Widget band({required bool leading, required double amount}) {
      final solid = palette.paper.withValues(alpha: amount.clamp(0.0, 1.0));
      final clear = palette.paper.withValues(alpha: 0);
      return IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: leading ? [solid, clear] : [clear, solid],
            ),
          ),
        ),
      );
    }

    return NotificationListener<Notification>(
      onNotification: _onNotification,
      child: Stack(
        children: [
          Positioned.fill(child: widget.child),
          if (lead > 0.002)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: widget.extent,
                child: band(leading: true, amount: lead),
              )
            else
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: widget.extent,
                child: band(leading: true, amount: lead),
              ),
          if (trail > 0.002)
            if (vertical)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: widget.extent,
                child: band(leading: false, amount: trail),
              )
            else
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: widget.extent,
                child: band(leading: false, amount: trail),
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
                  opacity: trail > 0.02 ? 1 : 0,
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
