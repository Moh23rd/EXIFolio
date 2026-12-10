import 'package:material_ui/material_ui.dart';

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
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(2)),
          child: Material(
            color: enabled
                ? palette.ink
                : palette.ink.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(2),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: BorderRadius.circular(2),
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
    return Pressable(
      child: TextButton(
        onPressed: busy ? null : onPressed,
        style: TextButton.styleFrom(
          foregroundColor: palette.ink,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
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

/// The back arrow used in the top bar of the inner screens.
class BackArrow extends StatelessWidget {
  const BackArrow({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: IconButton(
        onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back, size: 20),
        color: context.palette.ink,
        tooltip: 'Back',
      ),
    );
  }
}

/// A small square action used under the frame: icon, label, optional swatch.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.swatch,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Shows a colour instead of the icon, used for the frame colour tile.
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: 66,
              decoration: BoxDecoration(
                border: Border.all(color: palette.hairline),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (swatch != null)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: swatch,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.hairline),
                      ),
                    )
                  else
                    Icon(icon, size: 20, color: palette.ink),
                  const SizedBox(height: 8),
                  Text(
                    label.toUpperCase(),
                    style: AppText.label.copyWith(color: palette.ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
