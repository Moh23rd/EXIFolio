import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/app_updater.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// Tells the user about a new build, and starts the update if they agree.
Future<void> showUpdatePrompt(BuildContext context, AppUpdate update) async {
  final start = await showDialog<bool>(
    context: context,
    builder: (dialog) {
      final palette = dialog.palette;
      return AlertDialog(
        backgroundColor: palette.paper,
        title: Text(
          'Update ready',
          style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
        ),
        content: Text(
          'Version ${update.version} is ready. You have ${AppInfo.version}. '
          'The phone installs it over this copy, so your frames stay.',
          style: AppText.note.copyWith(color: palette.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('LATER'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('UPDATE'),
          ),
        ],
      );
    },
  );
  if (start != true || !context.mounted) return;
  final updater = const AppUpdater();
  if (!await updater.canInstall()) {
    if (!context.mounted) return;
    final allow = await _askToAllowInstalls(context);
    if (allow == true) await updater.allowInstalls();
    return;
  }
  if (!context.mounted) return;
  await _downloadAndInstall(context, update, updater);
}

Future<bool?> _askToAllowInstalls(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialog) {
      final palette = dialog.palette;
      return AlertDialog(
        backgroundColor: palette.paper,
        title: Text(
          'Allow installs',
          style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
        ),
        content: Text(
          'Android needs your permission before EXIFolio can install the '
          'update. Turn on "Allow from this source", then tap Check now in '
          'Settings.',
          style: AppText.note.copyWith(color: palette.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('NOT NOW'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('OPEN SETTINGS'),
          ),
        ],
      );
    },
  );
}

Future<void> _downloadAndInstall(
  BuildContext context,
  AppUpdate update,
  AppUpdater updater,
) async {
  final progress = ValueNotifier<double?>(null);
  final navigator = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DownloadDialog(progress: progress),
    ),
  );
  try {
    final apk = await updater.download(
      update,
      onProgress: (received, total) {
        if (total > 0) progress.value = received / total;
      },
    );
    await updater.install(apk);
    if (context.mounted) {
      _message(context, 'Follow the Android prompt to finish the update.');
    }
  } on Object {
    if (context.mounted) {
      _message(context, 'The update did not start. Try again later.');
    }
  } finally {
    progress.dispose();
    if (navigator.canPop()) navigator.pop();
  }
}

void _message(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The small download sheet: one line and a bar. It cannot be dismissed while
/// the APK is on its way.
class _DownloadDialog extends StatelessWidget {
  const _DownloadDialog({required this.progress});

  final ValueNotifier<double?> progress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: palette.paper,
        title: Text(
          'Getting the update',
          style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
        ),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (context, value, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                value == null
                    ? 'Starting the download…'
                    : 'Downloading ${(value * 100).round()}%',
                style: AppText.note.copyWith(color: palette.inkSoft),
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(value: value),
            ],
          ),
        ),
      ),
    );
  }
}
