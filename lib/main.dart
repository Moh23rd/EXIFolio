import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/app_updater.dart';
import 'services/temp_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw under the status and navigation bars. Each screen keeps its content
  // clear of them with SafeArea.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // No editor is open at cold start, so every picker and share copy from the
  // last run is stale. Remove all of them, even a copy from a minute ago. This
  // runs off the first frame, so a cold start stays fast.
  unawaited(TempStorage.cleanPickerCache());
  unawaited(TempStorage.cleanShareCache());
  // An update APK from the last run is stale, whether Android installed it or
  // the user cancelled.
  unawaited(AppUpdater.cleanDownloads());
  runApp(const ExifolioApp());
}
