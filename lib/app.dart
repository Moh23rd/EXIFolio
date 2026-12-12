import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/device_corners.dart';
import 'settings/settings_controller.dart';
import 'theme/app_theme.dart';

class ExifFrameApp extends StatefulWidget {
  const ExifFrameApp({super.key});

  @override
  State<ExifFrameApp> createState() => _ExifFrameAppState();
}

class _ExifFrameAppState extends State<ExifFrameApp> {
  final SettingsController _settings = SettingsController();
  double _screenRadius = DeviceCorners.fallback;

  @override
  void initState() {
    super.initState();
    _settings.load();
    // A phone that reports the glass corner gives the mono theme its radius.
    DeviceCorners.read().then((radius) {
      if (mounted && radius != _screenRadius) {
        setState(() => _screenRadius = radius);
      }
    });
  }

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      controller: _settings,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) {
          return MaterialApp(
            title: 'Frames',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(
              Brightness.light,
              style: _settings.themeStyle,
              screenRadius: _screenRadius,
            ),
            darkTheme: buildAppTheme(
              Brightness.dark,
              style: _settings.themeStyle,
              screenRadius: _screenRadius,
            ),
            themeMode: _settings.themeMode,
            // The system bars are clear, so the page runs to the screen edge.
            // Their icons follow the brightness of the page under them.
            builder: (context, child) {
              final dark = Theme.of(context).brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness:
                      dark ? Brightness.light : Brightness.dark,
                  statusBarBrightness:
                      dark ? Brightness.dark : Brightness.light,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarDividerColor: Colors.transparent,
                  systemNavigationBarIconBrightness:
                      dark ? Brightness.light : Brightness.dark,
                  systemNavigationBarContrastEnforced: false,
                  systemStatusBarContrastEnforced: false,
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            // A theme swap is instant: the paper corner and the squircle cannot
            // blend without a jump, because they are different shapes.
            themeAnimationDuration: Duration.zero,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
