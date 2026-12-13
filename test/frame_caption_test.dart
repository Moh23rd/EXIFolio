import 'package:exifframe/frames/frame_caption.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('captions with the same text are equal', () {
    const a = FrameCaption(details: 'Sony · 35mm');
    const b = FrameCaption(details: 'Sony · 35mm');
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(const FrameCaption(details: 'Canon · 50mm')));
  });
}
