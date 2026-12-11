import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// Keeps the frame in view while the controls scroll.
///
/// In landscape the frame is a fixed left pane and the controls take the
/// right pane. In portrait the frame is a fixed top pane and the controls
/// scroll below it. The preview never scrolls out of view.
class EditorWorkbench extends StatelessWidget {
  const EditorWorkbench({
    super.key,
    required this.preview,
    required this.controls,
    required this.status,
    this.previewKey,
  });

  final Widget preview;
  final Widget controls;

  /// A short line under the frame: shape, paper and file format.
  final String status;

  /// Lets a test find the fixed pane and check that it does not move.
  final Key? previewKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;
        final pane = _PreviewPane(
          key: previewKey,
          preview: preview,
          status: status,
          border: landscape
              ? Border(right: BorderSide(color: palette.hairline))
              : Border(bottom: BorderSide(color: palette.hairline)),
        );

        if (landscape) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: pane),
              Expanded(flex: 5, child: controls),
            ],
          );
        }

        final height = (constraints.maxHeight * 0.38).clamp(200.0, 390.0);
        return Column(
          children: [
            SizedBox(height: height, child: pane),
            Expanded(child: controls),
          ],
        );
      },
    );
  }
}

class _PreviewPane extends StatelessWidget {
  const _PreviewPane({
    super.key,
    required this.preview,
    required this.status,
    required this.border,
  });

  final Widget preview;
  final String status;
  final Border border;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.55),
        border: border,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: preview,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'PREVIEW',
                  style: AppText.label.copyWith(
                    color: palette.inkSoft,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    status.toUpperCase(),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(
                      color: palette.inkSoft,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
