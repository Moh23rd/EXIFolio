import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'primary_button.dart';

/// The top bar of the inner screens: back arrow, centred title, one action.
class ScreenBar extends StatelessWidget {
  const ScreenBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
      child: SizedBox(
        height: 52,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: BackArrow(onPressed: onBack),
            ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: Text(
                  title.toUpperCase(),
                  key: ValueKey(title),
                  style: AppText.label.copyWith(color: palette.ink),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: trailing ?? const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
