import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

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
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: enabled ? AppColors.ink : AppColors.ink.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(2),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 58,
            alignment: Alignment.center,
            child: busy
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.4,
                          valueColor: AlwaysStoppedAnimation(AppColors.surface),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        (busyLabel ?? label).toUpperCase(),
                        style: AppText.button.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                    ],
                  )
                : Text(
                    label.toUpperCase(),
                    style: AppText.button.copyWith(color: AppColors.surface),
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
    return TextButton(
      onPressed: busy ? null : onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.ink,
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
              style: AppText.button.copyWith(color: AppColors.ink),
            ),
    );
  }
}
