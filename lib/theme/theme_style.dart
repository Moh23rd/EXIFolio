/// The look of the app shell.
///
/// The frame designs keep their own paper colours; this choice only changes the
/// screens around the frame.
enum ThemeStyle {
  /// Warm paper, sharp editorial corners. The original look.
  paper('Paper'),

  /// Pure black and white, continuous corners (squircles).
  mono('Mono');

  const ThemeStyle(this.label);

  final String label;
}
