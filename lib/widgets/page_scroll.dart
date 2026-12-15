import 'package:material_ui/material_ui.dart';

import 'pixel_scroll.dart';
import 'scroll_fade.dart';

/// A vertical scroll area with one reading column.
///
/// The controls stay at a comfortable measure on tablets and in landscape,
/// instead of stretching across the whole window. The cut edge of the scroll
/// fades into the page.
class PageScroll extends StatefulWidget {
  const PageScroll({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 40),
    this.maxWidth = 680,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double maxWidth;

  @override
  State<PageScroll> createState() => _PageScrollState();
}

class _PageScrollState extends State<PageScroll> {
  final PixelScrollController _scroll = PixelScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollFade(
      child: ListView(
        controller: _scroll,
        padding: widget.padding,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
