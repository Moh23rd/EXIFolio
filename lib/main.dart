import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/app_updater.dart';
import 'services/device_name.dart';
import 'services/temp_storage.dart';
import 'services/unsaved_work_reminder.dart';

Future<void> main() async {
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
  // No editor is open at cold start, so any reminder left by a killed process
  // would point at work that is gone.
  unawaited(const UnsavedWorkReminder().cancel());
  // The One Day frame sets the phone name in its header. Read it before the
  // first frame, so the templates show their final text at once.
  await DeviceName.load();
  runApp(const ExifolioApp());
}
