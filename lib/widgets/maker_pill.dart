import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';

/// The small door at the foot of the settings page.
///
/// It says who built the app and holds a caret that points up. Pull the pill
/// up and it drives [pull] from 0 to 1; past the last notch it calls [onOpen].
/// A touch without a pull also opens it, for a hand that cannot drag.
///
/// Three small haptic ticks mark the pull, one at each third. A light tap
/// answers a pull that falls back, and a medium tap marks the open.
class MakerPill extends StatefulWidget {
  const MakerPill({super.key, required this.pull, required this.onOpen});

  /// The pull value, shared with the grain layer above the page.
  final ValueNotifier<double> pull;

  final Future<void> Function() onOpen;

  @override
  State<MakerPill> createState() => _MakerPillState();
}

class _MakerPillState extends State<MakerPill>
    with SingleTickerProviderStateMixin {
  /// The distance of a full pull, in logical pixels.
  static const _reach = 96.0;

  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(() => widget.pull.value = _spring.value);

  double _travel = 0;
  int _notch = 0;
  bool _opening = false;

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _begin() {
    _spring.stop();
    _travel = widget.pull.value * _reach;
    _notch = (widget.pull.value * 3).floor();
  }

  void _move(double dy) {
    final next = ((_travel - dy) / _reach).clamp(0.0, 1.0);
    _travel = next * _reach;
    widget.pull.value = next;
    final notch = (next * 3).floor();
    if (notch != _notch) {
      _notch = notch;
      // The tick stays quiet at the very start and at the very end, so the
      // open is the only strong tap in the gesture.
      if (next > 0.02 && next < 0.995) {
        unawaited(HapticFeedback.selectionClick());
      }
    }
  }

  void _end() {
    // A touch with no pull is a tap, and a full pull is a yes. Both open.
    if (widget.pull.value <= 0.02 || widget.pull.value >= 0.9) {
      unawaited(_open());
      return;
    }
    if (widget.pull.value > 0.12) {
      unawaited(HapticFeedback.lightImpact());
    }
    _spring.value = widget.pull.value;
    _spring.animateTo(0, curve: Curves.easeOutCubic);
  }

  void _cancel() {
    _spring.stop();
    _spring.value = widget.pull.value;
    _spring.animateTo(0, curve: Curves.easeOutCubic);
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    _spring.stop();
    // The page keeps the grain up while it rises, then rests the pull itself.
    unawaited(HapticFeedback.mediumImpact());
    await widget.onOpen();
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Semantics(
          button: true,
          label: 'Built by Moh23rd',
          hint: 'Pull up or tap to open the maker page',
          onTap: () => unawaited(_open()),
          child: RawGestureDetector(
            key: const ValueKey('maker-pill'),
            behavior: HitTestBehavior.opaque,
            gestures: <Type, GestureRecognizerFactory>{
              _PullRecognizer:
                  GestureRecognizerFactoryWithHandlers<_PullRecognizer>(
                    () => _PullRecognizer(),
                    (_PullRecognizer instance) {
                      instance
                        ..onStart = _begin
                        ..onMove = _move
                        ..onEnd = _end
                        ..onCancel = _cancel;
                    },
                  ),
            },
            child: Pressable(
              scale: 0.98,
              child: AnimatedBuilder(
                animation: widget.pull,
                builder: (context, child) {
                  final value = widget.pull.value;
                  return Transform.translate(
                    offset: Offset(0, -6 * value),
                    child: Transform.scale(
                      scale: 1 + 0.018 * value,
                      child: child,
                    ),
                  );
                },
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: palette.soft,
                    shape: StadiumBorder(
                      side: BorderSide(color: palette.hairline),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The one warm spot in the shell: the same highlighter
                        // yellow as the wordmark rule.
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppPalette.marker,
                            shape: BoxShape.circle,
                          ),
                          // The same geometric face as the page around it,
                          // set heavy so the one warm spot still reads.
                          child: Text(
                            'M',
                            style: AppText.display.copyWith(
                              fontSize: 19,
                              height: 1.1,
                              letterSpacing: -0.8,
                              fontWeight: FontWeight.w700,
                              fontVariations: const [
                                FontVariation('wght', 700),
                              ],
                              color: const Color(0xFF000000),
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Built by ',
                                style: AppText.value.copyWith(
                                  color: palette.inkSoft,
                                ),
                              ),
                              TextSpan(
                                text: 'Moh23rd',
                                style: AppText.valueStrong.copyWith(
                                  color: palette.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedBuilder(
                          animation: widget.pull,
                          builder: (context, _) => Container(
                            width: 30,
                            height: 30,
                            // The arrow is centred by the box, not by its
                            // own space, so it sits on the circle's middle.
                            alignment: Alignment.center,
                            decoration: ShapeDecoration(
                              color: palette.paper,
                              shape: CircleBorder(
                                side: BorderSide(color: palette.hairline),
                              ),
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -4 * widget.pull.value),
                              child: Icon(
                                Icons.keyboard_arrow_up_rounded,
                                size: 19,
                                color: palette.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes the pointer as soon as it lands on the pill, so the page below does
/// not claim the upward drag. A page scroll and the pull are both vertical
/// drags, and the page is older in the gesture arena; this recognizer accepts
/// at once, which keeps the pull on the control the finger chose.
class _PullRecognizer extends OneSequenceGestureRecognizer {
  VoidCallback? onStart;
  ValueChanged<double>? onMove;
  VoidCallback? onEnd;
  VoidCallback? onCancel;

  bool _active = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_active) {
      resolve(GestureDisposition.rejected);
      return;
    }
    _active = true;
    resolve(GestureDisposition.accepted);
    startTrackingPointer(event.pointer, event.transform);
    onStart?.call();
  }

  @override
  void handleEvent(PointerEvent event) {
    if (!_active) return;
    if (event is PointerMoveEvent) {
      onMove?.call(event.delta.dy);
      return;
    }
    if (event is PointerUpEvent) {
      _active = false;
      stopTrackingPointer(event.pointer);
      onEnd?.call();
      return;
    }
    if (event is PointerCancelEvent) {
      _active = false;
      stopTrackingPointer(event.pointer);
      onCancel?.call();
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'maker pull';
}
