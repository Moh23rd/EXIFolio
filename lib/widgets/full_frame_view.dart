import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../theme/app_theme.dart';
import 'frame_preview.dart';

/// The frame on a dark page, large enough to read every detail.
///
/// Pinch to zoom in on the caption, the settings line or the paper edge. The
/// frame is the same painter as the editor and the saved file, so nothing
/// changes between the small preview and this view.
class FullFrameScreen extends StatelessWidget {
  const FullFrameScreen({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    this.extraPhotos = const [],
    this.blurPhoto,
    this.alignment,
    this.paper,
    this.aspect,
    this.look = FrameLook.none,
  });

  /// The page is always dark, so its system bar icons are always light.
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

  /// The other photos of a multi-slot template such as Four.
  final List<ui.Image> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final double? aspect;
  final FrameLook look;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: const Color(0xFF141210),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 6,
                  boundaryMargin: const EdgeInsets.all(72),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 52, 12, 40),
                    child: Center(
                      child: FramePreview(
                        photo: photo,
                        extraPhotos: extraPhotos,
                        blurPhoto: blurPhoto,
                        caption: caption,
                        template: template,
                        alignment: alignment,
                        paper: paper,
                        aspect: aspect,
                        look: look,
                        shadow: false,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: Material(
                  color: const Color(0x66000000),
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, size: 20),
                    color: const Color(0xFFF7F2E8),
                    tooltip: 'Close preview',
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 10,
                child: IgnorePointer(
                  child: Text(
                    'PINCH TO ZOOM',
                    textAlign: TextAlign.center,
                    style: AppText.micro.copyWith(
                      color: const Color(0x99F7F2E8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
