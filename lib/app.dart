import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'settings/settings_controller.dart';
import 'theme/app_theme.dart';

class ExifFrameApp extends StatefulWidget {
  const ExifFrameApp({super.key});

  @override
  State<ExifFrameApp> createState() => _ExifFrameAppState();
}

class _ExifFrameAppState extends State<ExifFrameApp> {
  final SettingsController _settings = SettingsController();

  @override
  void initState() {
    super.initState();
    _settings.load();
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
            title: 'ExifFrame',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: _settings.themeMode,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
