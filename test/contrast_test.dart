import 'package:exifframe/theme/app_palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 2.1 contrast ratio: (lighter + 0.05) / (darker + 0.05).
double _ratio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('Mono text meets WCAG AA', () {
    for (final palette in [AppPalette.monoLight, AppPalette.monoDark]) {
      final dark = palette.isDark;
      // 4.5 is the AA limit for normal text. The secondary text is 12.5 to
      // 15 pixels, so it is normal text.
      expect(
        _ratio(palette.inkSoft, palette.paper),
        greaterThanOrEqualTo(4.5),
        reason: 'secondary text on the page, dark=$dark',
      );
      expect(
        _ratio(palette.inkSoft, palette.surface),
        greaterThanOrEqualTo(4.5),
        reason: 'secondary text on a surface, dark=$dark',
      );
      expect(
        _ratio(palette.ink, palette.paper),
        greaterThanOrEqualTo(4.5),
        reason: 'main text on the page, dark=$dark',
      );
      expect(
        _ratio(palette.paper, palette.ink),
        greaterThanOrEqualTo(4.5),
        reason: 'text on an ink button, dark=$dark',
      );
      expect(
        _ratio(palette.ink, palette.soft),
        greaterThanOrEqualTo(4.5),
        reason: 'text on a quiet button, dark=$dark',
      );
    }
  });

  test('Paper text meets WCAG AA', () {
    for (final palette in [AppPalette.light, AppPalette.dark]) {
      final dark = palette.isDark;
      expect(
        _ratio(palette.inkSoft, palette.paper),
        greaterThanOrEqualTo(4.5),
        reason: 'secondary text on the page, dark=$dark',
      );
      expect(
        _ratio(palette.ink, palette.soft),
        greaterThanOrEqualTo(4.5),
        reason: 'text on a quiet button, dark=$dark',
      );
    }
  });
}
