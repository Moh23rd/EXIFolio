import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'padded_fade.dart';
import 'primary_button.dart';

/// The top bar of the inner screens: back, a small eyebrow, a large title and
/// one action. The skin of every page is the same: the bar sits on the page
/// gutter and the title is the biggest type under it.
class ScreenBar extends StatelessWidget {
  const ScreenBar({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
    this.onBack,
  });

  final String title;

  /// A quiet line above the title: `TEMPLATE`, `COLOUR`, `APP`.
  final String? eyebrow;

  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Row(
        children: [
          BackArrow(onPressed: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    eyebrow!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 5),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) =>
                      PaddedFadeTransition(opacity: animation, child: child),
                  child: Text(
                    title,
                    key: ValueKey(title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(
                      color: palette.ink,
                      fontSize: 24,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}
