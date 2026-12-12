import 'package:material_ui/material_ui.dart';

/// The corner language of the shell.
///
/// [paper] keeps a small square corner. The mono style uses a continuous
/// corner: a squircle where the straight edge bends into the arc with no seam.
/// It draws with [RoundedSuperellipseBorder], the native superellipse shape.
/// Its radius comes from the corner of the phone display, so the on-screen
/// curves turn at the same rate as the hardware corner.
@immutable
class AppCorners extends ThemeExtension<AppCorners> {
  const AppCorners({required this.radius, required this.continuous});

  static const paper = AppCorners(radius: 2, continuous: false);

  /// The outer radius of the shell, in logical pixels.
  final double radius;

  /// True for a continuous corner (squircle).
  final bool continuous;

  /// A tile in the middle of a page: smaller than the shell corner, so the
  /// curve still reads as one family.
  double get tile => continuous ? 16 : 2;

  /// The radius of a control nested inside a surface with this corner. The two
  /// curves share one centre when the inner radius is the outer radius less
  /// the gap. The paper style keeps one small radius everywhere.
  double inside(double gap) =>
      continuous ? (radius - gap).clamp(0, radius) : radius;

  /// The same rule for a tile with a given radius rather than the shell.
  double within(double outer, double gap) =>
      continuous ? (outer - gap).clamp(0, outer) : radius;

  OutlinedBorder shape([double? value, BorderSide side = BorderSide.none]) {
    final corners = BorderRadius.circular(value ?? radius);
    return continuous
        ? RoundedSuperellipseBorder(borderRadius: corners, side: side)
        : RoundedRectangleBorder(borderRadius: corners, side: side);
  }

  @override
  AppCorners copyWith({double? radius, bool? continuous}) {
    return AppCorners(
      radius: radius ?? this.radius,
      continuous: continuous ?? this.continuous,
    );
  }

  @override
  AppCorners lerp(covariant AppCorners? other, double t) {
    if (other == null) return this;
    return AppCorners(
      radius: radius + (other.radius - radius) * t,
      continuous: t < 0.5 ? continuous : other.continuous,
    );
  }
}

extension AppCornersContext on BuildContext {
  AppCorners get corners =>
      Theme.of(this).extension<AppCorners>() ?? AppCorners.paper;
}
