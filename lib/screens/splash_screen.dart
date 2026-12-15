import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../widgets/app_mark.dart';
import '../widgets/padded_fade.dart';
import '../widgets/wordmark.dart';

/// The first page after a cold start.
///
/// It draws the mark: the tile settles, the caption dash grows, and the
/// wordmark rises under it. Then the page fades away and the home screen takes
/// over. The whole thing runs for one second.
///
/// It does not show when the app comes back from the background: the root
/// widget stays alive, and only a new process starts here.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onReveal, required this.onDone});

  /// Called once, while the page fades, so the home screen can start under it.
  final VoidCallback onReveal;

  /// Called once, when the page is gone.
  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  late final Animation<double> _markIn = CurvedAnimation(
    parent: _run,
    curve: const Interval(0, 0.42, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _dash = CurvedAnimation(
    parent: _run,
    curve: const Interval(0.16, 0.56, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _word = CurvedAnimation(
    parent: _run,
    curve: const Interval(0.38, 0.72, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _leave = CurvedAnimation(
    parent: _run,
    curve: const Interval(0.8, 1, curve: Curves.easeInCubic),
  );

  bool _revealed = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _run.addListener(() {
      if (!_revealed && _run.value >= 0.78) {
        _revealed = true;
        widget.onReveal();
      }
    });
    _run.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
    // Start when the first frame has reached the screen. A slow phone can take
    // a second to raster the first frame, and a clock that starts before that
    // would finish the page before anyone sees it.
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) => _start());
    // A headless engine reports no raster, so this clock keeps the page moving
    // there too. On a phone the raster almost always wins.
    Timer(const Duration(milliseconds: 2500), _start);
  }

  void _start() {
    if (!mounted || _started) return;
    _started = true;
    _run.forward();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedBuilder(
      animation: _run,
      builder: (context, _) {
        // The layer holds the whole page, and the paper fills all of it, so
        // its box is larger than any glyph: no ground is needed here.
        return Opacity(
          opacity: 1 - _leave.value,
          // A Material ancestor gives the text its normal style. Without it,
          // the wordmark would inherit the debug yellow underline for text
          // that is not on a Material surface.
          child: Material(
            color: palette.paper,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.scale(
                    scale: 0.96 + 0.04 * _markIn.value,
                    // The mark is drawn shapes that fill its tile, not text,
                    // so its layer box already covers all of it.
                    child: Opacity(
                      opacity: 0.35 + 0.65 * _markIn.value,
                      child: AppMark(size: 92, dash: _dash.value),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Transform.translate(
                    offset: Offset(0, 8 * (1 - _word.value)),
                    child: PaddedFade(
                      opacity: _word.value,
                      child: const Wordmark(fontSize: 23),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
