import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Softens the edge of a scroll area while more content lies past it.
///
/// A scroll view that is cut off at a hard edge looks like a mistake. This
/// fades the content into the page instead. The fade only appears when the
/// content really scrolls, so a short list keeps clean edges. An optional
/// chevron shows that another direction holds more.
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
  bool _scrolls = false;
  bool _before = false;
  bool _after = false;

  void _read(ScrollMetrics metrics) {
    final scrolls =
        metrics.axis == widget.axis && metrics.maxScrollExtent > 0.5;
    final before = scrolls && metrics.pixels > 0.5;
    final after = scrolls && metrics.pixels < metrics.maxScrollExtent - 0.5;
    if (scrolls == _scrolls && before == _before && after == _after) return;
    // Metrics can arrive during layout, so the rebuild waits for the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _scrolls = scrolls;
        _before = before;
        _after = after;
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
    final clear = palette.paper.withValues(alpha: 0);

    Widget fade({required bool leading}) {
      return IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: leading ? [palette.paper, clear] : [clear, palette.paper],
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
          if (_scrolls && _before)
            Positioned(
              top: vertical ? 0 : null,
              left: 0,
              right: vertical ? 0 : null,
              bottom: vertical ? null : 0,
              width: vertical ? null : widget.extent,
              height: vertical ? widget.extent : null,
              child: fade(leading: true),
            ),
          if (_scrolls && _after)
            Positioned(
              bottom: vertical ? 0 : null,
              right: 0,
              left: vertical ? 0 : null,
              top: vertical ? null : 0,
              width: vertical ? null : widget.extent,
              height: vertical ? widget.extent : null,
              child: fade(leading: false),
            ),
          if (widget.trailingHint && _scrolls && _after)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 24,
              child: IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: palette.inkSoft,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
