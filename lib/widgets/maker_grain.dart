import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// A number that is the same each run, from 0 to 1. The grain uses it to place
/// and size each speck, so the field is steady while it moves.
double makerHash(int n) {
  var x = (n + 1) * 0x27d4eb2d;
  x = (x ^ (x >> 15)) * 0x85ebca6b;
  x = (x ^ (x >> 13)) * 0xc2b2ae35;
  x = x ^ (x >> 16);
  return (x & 0x7fffffff) / 0x7fffffff;
}

/// A wash of tiny grain that rises up the screen.
///
/// [intensity] drives the wash: at zero the layer paints nothing. While the
/// value is above zero a private clock moves the specks, and it stops as soon
/// as the value returns to zero, so an idle page schedules no frames. The same
/// layer serves the pull on the settings page and the entrance of the maker
/// page.
class MakerGrainLayer extends StatefulWidget {
  const MakerGrainLayer({
    super.key,
    required this.intensity,
    this.ghost,
    this.speed = 1,
  });

  final ValueListenable<double> intensity;

  /// A large, faint word behind the grain. The pull shows the maker name here.
  final String? ghost;

  final double speed;

  @override
  State<MakerGrainLayer> createState() => _MakerGrainLayerState();
}

class _MakerGrainLayerState extends State<MakerGrainLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void initState() {
    super.initState();
    widget.intensity.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(MakerGrainLayer old) {
    super.didUpdateWidget(old);
    if (old.intensity != widget.intensity) {
      old.intensity.removeListener(_sync);
      widget.intensity.addListener(_sync);
      _sync();
    }
  }

  void _sync() {
    final run = widget.intensity.value > 0.001;
    if (run && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!run && _clock.isAnimating) {
      _clock
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    widget.intensity.removeListener(_sync);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedBuilder(
      animation: Listenable.merge([_clock, widget.intensity]),
      builder: (context, _) {
        final value = widget.intensity.value.clamp(0.0, 1.0);
        if (value <= 0.001) return const SizedBox.shrink();
        return Stack(
          fit: StackFit.expand,
          children: [
            if (widget.ghost != null)
              Center(
                child: Opacity(
                  opacity: value * 0.06,
                  child: Transform.translate(
                    offset: Offset(0, 26.0 * (1 - value)),
                    child: Text(
                      widget.ghost!,
                      maxLines: 1,
                      style: AppText.display.copyWith(
                        fontSize: 58,
                        letterSpacing: -2,
                        color: palette.ink,
                      ),
                    ),
                  ),
                ),
              ),
            CustomPaint(
              painter: _GrainPainter(
                time: _clock.value * 12 * widget.speed,
                pull: value,
                color: palette.ink,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter({
    required this.time,
    required this.pull,
    required this.color,
  });

  /// Seconds on the wash clock.
  final double time;

  final double pull;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (pull <= 0.001 || size.isEmpty) return;
    final p = Curves.easeOutCubic.transform(pull.clamp(0.0, 1.0));

    // A soft lift at the bottom, so the page reads as a sheet on the move.
    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 1.08),
        radius: 1.1,
        colors: [
          color.withValues(alpha: 0.055 * p),
          color.withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);

    for (var i = 0; i < 150; i++) {
      final a = makerHash(i * 7 + 1);
      final b = makerHash(i * 7 + 2);
      final c = makerHash(i * 7 + 3);
      final d = makerHash(i * 7 + 4);
      final e = makerHash(i * 7 + 5);

      final speed = 0.35 + b * 1.1;
      const span = 1.35;
      final flow =
          (c + time * (0.06 + 0.10 * speed) + p * (0.28 + 0.55 * speed)) % span;
      final x = a * size.width + math.sin(time * 0.5 + d * 6.283) * 5;
      final y = size.height * (1.06 - flow);
      final fade = ((span - flow) / span).clamp(0.0, 1.0);
      final alpha = (p * (0.05 + e * 0.22) * math.pow(fade, 1.4).toDouble())
          .clamp(0.0, 1.0)
          .toDouble();
      if (alpha < 0.004) continue;

      final width = 0.7 + d * 1.6;
      final height = 1.0 + e * 3.4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, width, height),
          const Radius.circular(1),
        ),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_GrainPainter old) =>
      old.time != time || old.pull != pull || old.color != color;
}
