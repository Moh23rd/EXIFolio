import 'package:material_ui/material_ui.dart';

/// The corner language of the shell.
///
/// The app always uses a continuous corner: a squircle where the straight edge
/// bends into the arc with no seam. It draws with [RoundedSuperellipseBorder],
/// the native superellipse shape. Its radius comes from the corner of the phone
/// display, so the on-screen curves turn at the same rate as the hardware
/// corner.
@immutable
class AppCorners extends ThemeExtension<AppCorners> {
  const AppCorners({required this.radius});

  /// The outer radius of the shell, in logical pixels.
  final double radius;

  /// True for a continuous corner (squircle). The shell has no other style.
  bool get continuous => true;

  /// A tile in the middle of a page: smaller than the shell corner, so the
  /// curve still reads as one family.
  double get tile => 16;

  /// The radius of a control nested inside a surface with this corner. The two
  /// curves share one centre when the inner radius is the outer radius less
  /// the gap.
  double inside(double gap) => (radius - gap).clamp(0, radius);

  /// The same rule for a tile with a given radius rather than the shell.
  double within(double outer, double gap) => (outer - gap).clamp(0, outer);

  OutlinedBorder shape([double? value, BorderSide side = BorderSide.none]) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(value ?? radius),
      side: side,
    );
  }

  @override
  AppCorners copyWith({double? radius}) {
    return AppCorners(radius: radius ?? this.radius);
  }

  @override
  AppCorners lerp(covariant AppCorners? other, double t) {
    if (other == null) return this;
    return AppCorners(radius: radius + (other.radius - radius) * t);
  }
}

extension AppCornersContext on BuildContext {
  AppCorners get corners =>
      Theme.of(this).extension<AppCorners>() ?? const AppCorners(radius: 24);
}
