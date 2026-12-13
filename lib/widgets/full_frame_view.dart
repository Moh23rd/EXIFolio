import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_look.dart';
import '../frames/frame_palette.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../theme/app_theme.dart';
import 'frame_preview.dart';

/// The frame on a black page, large enough to read every detail.
///
/// Pinch to zoom in on the caption, the settings line or the paper edge. A tap
/// outside the frame closes the view, so the user never has to find the close
/// button. The page uses black and white only, to stay out of the way of the
/// frame.
class FullFrameScreen extends StatefulWidget {
  const FullFrameScreen({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    this.extraPhotos = const [],
    this.blurPhoto,
    this.alignment,
    this.paper,
    this.palette,
    this.aspect,
    this.look = FrameLook.none,
  });

  /// The page is always black, so its system bar icons are always light.
  /// This style beats the app-wide one, which follows the theme brightness.
  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  );

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four. A null is an
  /// empty box.
  final List<ui.Image?> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final FramePalette? palette;
  final double? aspect;
  final FrameLook look;

  @override
  State<FullFrameScreen> createState() => _FullFrameScreenState();
}

class _FullFrameScreenState extends State<FullFrameScreen> {
  final GlobalKey _frameKey = GlobalKey();

  void _close() => Navigator.of(context).maybePop();

  /// True when [point] lies on the frame, including a zoomed and moved frame.
  bool _onFrame(Offset point) {
    final box = _frameKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return false;
    final topLeft = box.localToGlobal(Offset.zero);
    final bottomRight = box.localToGlobal(box.size.bottomRight(Offset.zero));
    return Rect.fromPoints(topLeft, bottomRight).contains(point);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: FullFrameScreen.overlayStyle,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              if (!_onFrame(details.globalPosition)) _close();
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 6,
                    boundaryMargin: const EdgeInsets.all(72),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 48, 12, 36),
                      child: Center(
                        // A tap on the frame itself must not close the view.
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {},
                          child: KeyedSubtree(
                            key: _frameKey,
                            child: FramePreview(
                              photo: widget.photo,
                              extraPhotos: widget.extraPhotos,
                              blurPhoto: widget.blurPhoto,
                              caption: widget.caption,
                              template: widget.template,
                              alignment: widget.alignment,
                              paper: widget.paper,
                              palette: widget.palette,
                              aspect: widget.aspect,
                              look: widget.look,
                              shadow: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 4,
                  child: IconButton(
                    onPressed: _close,
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: Colors.white,
                    tooltip: 'Close preview',
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: IgnorePointer(
                    child: Text(
                      'PINCH TO ZOOM · TAP OUTSIDE TO CLOSE',
                      textAlign: TextAlign.center,
                      style: AppText.micro.copyWith(color: Colors.white54),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
