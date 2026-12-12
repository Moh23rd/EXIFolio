import 'package:material_ui/material_ui.dart';

import 'scroll_fade.dart';

/// A vertical scroll area with one reading column.
///
/// The controls stay at a comfortable measure on tablets and in landscape,
/// instead of stretching across the whole window. The cut edge of the scroll
/// fades into the page.
class PageScroll extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return ScrollFade(
      child: ListView(
        padding: padding,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
