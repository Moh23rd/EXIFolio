import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/temp_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw under the status and navigation bars. Each screen keeps its content
  // clear of them with SafeArea.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Remove photo copies that an earlier run left in the app cache. This runs
  // off the first frame, so a cold start stays fast.
  unawaited(TempStorage.cleanPickerCache());
  unawaited(TempStorage.cleanShareCache());
  runApp(const ExifolioApp());
}
