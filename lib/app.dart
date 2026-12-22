import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'guide/guide_controller.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/device_corners.dart';
import 'services/editor_session_store.dart';
import 'settings/settings_controller.dart';
import 'theme/app_theme.dart';

class ExifolioApp extends StatefulWidget {
  const ExifolioApp({super.key, this.restoredSession});

  /// A saved unsaved editor session from the last run, if any.
  final EditorSession? restoredSession;

  @override
  State<ExifolioApp> createState() => _ExifolioAppState();
}

class _ExifolioAppState extends State<ExifolioApp> with WidgetsBindingObserver {
  final SettingsController _settings = SettingsController();
  final GuideController _guide = GuideController();
  final GlobalKey<ScaffoldMessengerState> _messenger =
      GlobalKey<ScaffoldMessengerState>();
  double _screenRadius = DeviceCorners.fallback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _settings.dispose();
    _guide.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A snackbar that was on screen when the phone switched away can come
    // back without its timer. Clear it, so it does not cover the page.
    _messenger.currentState?.hideCurrentSnackBar();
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
              scaffoldMessengerKey: _messenger,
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
              home: _Root(restoredSession: widget.restoredSession),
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
  const _Root({this.restoredSession});

  final EditorSession? restoredSession;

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
        if (_home) HomeScreen(restoredSession: widget.restoredSession),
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
