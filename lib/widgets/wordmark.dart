import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// The app name, with the two highlighter rules under it: one thin full line,
/// and one short, heavier line below. The splash and the home header share it,
/// so the mark reads the same in both places.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.fontSize = 22});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'EXIFolio',
            style: AppText.wordmark.copyWith(
              color: context.palette.ink,
              fontSize: fontSize,
              letterSpacing: -0.4,
              // The two rules are drawn below. Never inherit a text underline.
              decoration: TextDecoration.none,
            ),
          ),
          SizedBox(height: fontSize * 0.15),
          const SizedBox(
            height: 1.5,
            child: DecoratedBox(
              decoration: BoxDecoration(color: AppPalette.marker),
            ),
          ),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.center,
            child: FractionallySizedBox(
              widthFactor: 0.52,
              child: Container(
                height: 2.5,
                decoration: BoxDecoration(
                  color: AppPalette.marker,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
