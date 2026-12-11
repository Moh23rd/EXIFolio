import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Runs the Mono screenshot test and writes each shot to `preview/device/`.
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final file = File('preview/device/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    return true;
  },
);
