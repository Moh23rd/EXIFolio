/// The look of the app shell.
///
/// The frame designs keep their own paper colours; this choice only changes the
/// screens around the frame. Mono is the design language of the app: black and
/// white, continuous corners and a stage behind every frame. Paper keeps the
/// earlier warm palette as an alternative.
enum ThemeStyle {
  /// Pure black and white, continuous corners (squircles).
  mono('Mono'),

  /// Warm paper, sharp editorial corners. The earlier look.
  paper('Paper');

  const ThemeStyle(this.label);

  final String label;
}
