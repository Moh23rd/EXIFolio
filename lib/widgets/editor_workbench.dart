import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'app_route.dart';

/// Keeps the frame in view while the controls scroll.
///
/// In landscape the frame is a fixed left pane and the controls take the
/// right pane. In portrait the frame is a fixed top pane and the controls
/// scroll below it. The preview never scrolls out of view, and it uses nearly
/// half of the short side so the frame stays readable.
class EditorWorkbench extends StatelessWidget {
  const EditorWorkbench({
    super.key,
    required this.preview,
    required this.controls,
    required this.status,
    this.previewKey,
    this.fullPreview,
  });

  final Widget preview;
  final Widget controls;

  /// A short line under the frame: shape, paper and file format.
  final String status;

  /// Lets a test find the fixed pane and check that it does not move.
  final Key? previewKey;

  /// A full-screen view of the same frame. When it is set, the pane shows an
  /// expand button and the frame itself opens it on a tap.
  final Widget? fullPreview;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final expand = fullPreview == null
        ? null
        : () => Navigator.of(context).push(appRoute((context) => fullPreview!));

    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;
        final pane = _PreviewPane(
          key: previewKey,
          preview: preview,
          status: status,
          onExpand: expand,
          border: landscape
              ? Border(right: BorderSide(color: palette.hairline))
              : Border(bottom: BorderSide(color: palette.hairline)),
        );

        if (landscape) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: pane),
              Expanded(flex: 4, child: controls),
            ],
          );
        }

        final height = (constraints.maxHeight * 0.47).clamp(250.0, 540.0);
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
    required this.onExpand,
    required this.border,
  });

  final Widget preview;
  final String status;
  final VoidCallback? onExpand;
  final Border border;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final expand = onExpand;
    final frame = RepaintBoundary(child: preview);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.55),
        border: border,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: expand == null
                      ? frame
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: expand,
                          child: frame,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 6),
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
                if (expand != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: expand,
                    icon: const Icon(Icons.open_in_full, size: 14),
                    color: palette.ink,
                    tooltip: 'Open full preview',
                    padding: EdgeInsets.zero,
                    splashRadius: 16,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
