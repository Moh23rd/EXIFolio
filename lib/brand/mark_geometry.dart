/// The shape of the EXIFolio mark, in fractions of the icon tile.
///
/// One set of numbers drives the launcher icon (`tool/make_icon.dart`), the
/// themed icon vector and the splash screen (`lib/widgets/app_mark.dart`), so
/// the mark cannot drift between them. This file has no imports and no
/// Flutter widgets: the icon tool runs it with plain Dart.
abstract final class MarkGeometry {
  /// The white print card, inside the tile.
  static const cardLeft = 0.150;
  static const cardTop = 0.118;
  static const cardRight = 0.850;
  static const cardBottom = 0.882;

  /// The card corner, as a fraction of the tile (0.088 of the tile is about
  /// 0.126 of the card width).
  static const cardRadius = 0.088;

  /// The black photo window, inside the card.
  static const windowLeft = 0.212;
  static const windowTop = 0.176;
  static const windowRight = 0.788;
  static const windowBottom = 0.585;
  static const windowRadius = 0.030;

  /// The caption dash under the window, centred. It is about half the width
  /// of the card, like a short line of caption text.
  static const dashLeft = 0.318;
  static const dashTop = 0.635;
  static const dashRight = 0.682;
  static const dashBottom = 0.672;

  /// The adaptive icon shows the mark inside the middle of its 108 unit
  /// canvas. This is the card width there, in units.
  static const adaptiveCardWidth = 43.2;
}
