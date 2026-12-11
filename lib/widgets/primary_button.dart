import 'package:material_ui/material_ui.dart';

import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';

/// The one strong action on a screen: dark ink block, small letter-spaced label.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.busyLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final String? busyLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final radius = corners.inside(8);
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: ShapeDecoration(shape: corners.shape(radius)),
          child: Material(
            color: enabled ? palette.ink : palette.ink.withValues(alpha: 0.55),
            borderRadius: corners.circular(radius),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: corners.circular(radius),
              child: Container(
                height: 58,
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: busy
                      ? Row(
                          key: const ValueKey('busy'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.4,
                                valueColor: AlwaysStoppedAnimation(
                                  palette.paper,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              (busyLabel ?? label).toUpperCase(),
                              style: AppText.button.copyWith(
                                color: palette.paper,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          label.toUpperCase(),
                          key: const ValueKey('label'),
                          style: AppText.button.copyWith(color: palette.paper),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet text action, for example `Export` in the editor bar.
class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Pressable(
      child: TextButton(
        onPressed: busy ? null : onPressed,
        style: TextButton.styleFrom(
          foregroundColor: palette.ink,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: corners.shape(corners.inside(10)),
        ),
        child: busy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.4),
              )
            : Text(
                label.toUpperCase(),
                style: AppText.button.copyWith(color: palette.ink),
              ),
      ),
    );
  }
}

/// A bar icon: settings, back. The mono style puts it in a squircle that is
/// concentric with the display corner; the paper style keeps a bare icon.
class IconAction extends StatelessWidget {
  const IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    if (!corners.continuous) {
      return Pressable(
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          color: palette.ink,
          tooltip: tooltip,
        ),
      );
    }
    return Pressable(
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: GestureDetector(
            onTap: onPressed,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                shape: corners.shape(
                  corners.inside(10),
                  BorderSide(color: palette.hairline),
                ),
                color: Colors.transparent,
              ),
              child: Icon(icon, size: 20, color: palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// The back arrow used in the top bar of the inner screens.
class BackArrow extends StatelessWidget {
  const BackArrow({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconAction(
      icon: Icons.arrow_back,
      tooltip: 'Back',
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
