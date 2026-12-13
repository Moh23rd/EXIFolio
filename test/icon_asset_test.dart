import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

void main() {
  test('the themed icon cuts the caption dash out of the card', () {
    final xml = File('$_res/drawable/ic_launcher_monochrome.xml')
        .readAsStringSync();
    final paths = RegExp(r'<path\b').allMatches(xml).length;
    expect(
      paths,
      1,
      reason: 'one evenOdd path must carry the card, window and dash',
    );
    expect(xml, contains('android:fillType="evenOdd"'));
    final data =
        RegExp(r'android:pathData="([^"]+)"').firstMatch(xml)?.group(1) ?? '';
    // Three subpaths: the card, the window cutout and the dash cutout.
    expect(RegExp('M').allMatches(data).length, 3);
    expect(data, contains('M43.91'));
  });

  test('the adaptive icon uses the themed layer', () {
    final xml = File('$_res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    expect(xml, contains('@drawable/ic_launcher_monochrome'));
  });

  test('the adaptive layers exist at every density', () {
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(
        File('$_res/mipmap-$density/ic_launcher_foreground.png').existsSync(),
        isTrue,
        reason: 'missing foreground for $density',
      );
      expect(
        File('$_res/mipmap-$density/ic_launcher_background.png').existsSync(),
        isTrue,
        reason: 'missing background for $density',
      );
    }
  });
}
