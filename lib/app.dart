import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'guide/guide_controller.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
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
  final GuideController _guide = GuideController();
  double _screenRadius = DeviceCorners.fallback;

  @override
  void initState() {
    super.initState();
    _settings.load();
    _guide.load();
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
    _guide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      controller: _settings,
      child: GuideScope(
        controller: _guide,
        child: ListenableBuilder(
          listenable: _settings,
          builder: (context, _) {
            return MaterialApp(
              title: 'EXIFolio',
              debugShowCheckedModeBanner: false,
              theme: buildAppTheme(
                Brightness.light,
                screenRadius: _screenRadius,
              ),
              darkTheme: buildAppTheme(
                Brightness.dark,
                screenRadius: _screenRadius,
              ),
              themeMode: _settings.themeMode,
              // The app has one style, so a theme change is a clean swap, not
              // a slow blend of two palettes.
              themeAnimationDuration: Duration.zero,
              // The system bars are clear, so the page runs to the screen edge.
              // Their icons follow the brightness of the page under them.
              builder: (context, child) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: dark
                        ? Brightness.light
                        : Brightness.dark,
                    statusBarBrightness: dark
                        ? Brightness.dark
                        : Brightness.light,
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarDividerColor: Colors.transparent,
                    systemNavigationBarIconBrightness: dark
                        ? Brightness.light
                        : Brightness.dark,
                    systemNavigationBarContrastEnforced: false,
                    systemStatusBarContrastEnforced: false,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const _Root(),
            );
          },
        ),
      ),
    );
  }
}

/// The cold-start page, then the home page.
///
/// The home screen is built under the splash while it fades, so its own
/// entrance carries on from the splash with no blank frame between them.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _home = false;
  bool _splash = true;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (_home) const HomeScreen(),
        if (_splash)
          SplashScreen(
            onReveal: () {
              if (mounted) setState(() => _home = true);
            },
            onDone: () {
              if (mounted) setState(() => _splash = false);
            },
          ),
      ],
    );
  }
}
