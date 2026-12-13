import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/app_updater.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// Tells the user about a new build, and starts the update if they agree.
///
/// When the phone still needs permission to install apps, the app opens the
/// phone setting and then waits there. As soon as the user turns the switch on
/// and comes back, the download starts by itself: there is no second check and
/// no second tap on Update.
Future<void> showUpdatePrompt(
  BuildContext context,
  AppUpdate update, {
  AppUpdater updater = const AppUpdater(),
}) async {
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
  if (!await updater.canInstall()) {
    if (!context.mounted) return;
    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AllowInstallsDialog(updater: updater),
    );
    if (allowed != true || !context.mounted) return;
  }
  if (!context.mounted) return;
  await _downloadAndInstall(context, update, updater);
}

/// Asks for the Android install permission. It stays open while the user is in
/// the phone settings, and it closes itself with `true` when the switch is on,
/// so the update continues without another tap.
class _AllowInstallsDialog extends StatefulWidget {
  const _AllowInstallsDialog({required this.updater});

  final AppUpdater updater;

  @override
  State<_AllowInstallsDialog> createState() => _AllowInstallsDialogState();
}

class _AllowInstallsDialogState extends State<_AllowInstallsDialog>
    with WidgetsBindingObserver {
  bool _waiting = false;
  bool _tried = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waiting) _check();
  }

  Future<void> _openSettings() async {
    setState(() {
      _tried = true;
      _waiting = true;
    });
    await widget.updater.allowInstalls();
  }

  Future<void> _check() async {
    // One check at a time. Two quick resumes must not pop twice.
    if (_checking) return;
    _checking = true;
    try {
      // The phone writes the setting as the app comes back. Give it a moment,
      // then read the permission again.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      final allowed = await widget.updater.canInstall();
      if (!mounted) return;
      if (allowed) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _waiting = false);
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = _waiting
        ? 'Waiting for the switch. Turn on "Allow from this source", then '
              'come back. EXIFolio continues by itself.'
        : _tried
        ? 'The switch is still off. Turn on "Allow from this source", then '
              'come back.'
        : 'Android needs your permission before EXIFolio can install the '
              'update. Turn on "Allow from this source" on the next screen.';
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: palette.paper,
        title: Text(
          'Allow installs',
          style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: AppText.note.copyWith(color: palette.inkSoft)),
            if (_waiting) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('NOT NOW'),
          ),
          TextButton(
            onPressed: _openSettings,
            child: Text(_tried ? 'OPEN SETTINGS AGAIN' : 'OPEN SETTINGS'),
          ),
        ],
      ),
    );
  }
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
