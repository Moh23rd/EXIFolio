import 'dart:async';
import 'dart:io';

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
      return _PromptDialog(
        title: 'Update ready',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              update.rebuilt
                  ? 'A newer build of version ${update.version} is ready. '
                        'The phone installs it over this copy, so your frames '
                        'stay.'
                  : 'Version ${update.version} is ready. You have '
                        '${AppInfo.version}. The phone installs it over this '
                        'copy, so your frames stay.',
              style: AppText.note.copyWith(color: palette.inkSoft),
            ),
            const SizedBox(height: 12),
            Text(
              'Play Protect may warn about this new app. That is expected. '
              'If it offers a scan, tap Scan app. If it blocks the install, '
              'tap More details, then Install anyway. If it says your device '
              'may be at risk, tap Keep app.',
              style: AppText.note.copyWith(color: palette.inkSoft),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('LATER'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            style: _primaryAction(dialog),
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

/// Shared layout for the updater dialogs. The title and actions stay fixed;
/// the body scrolls when the text is large. Narrow screens get small side
/// margins, and short screens get tight vertical padding, so the body still
/// has room at 320dp and 200% font.
class _PromptDialog extends StatelessWidget {
  const _PromptDialog({
    required this.title,
    required this.content,
    this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final compact = MediaQuery.sizeOf(context).height < 420;
    return AlertDialog(
      backgroundColor: palette.paper,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      titlePadding: compact ? const EdgeInsets.fromLTRB(24, 12, 24, 0) : null,
      contentPadding: compact ? const EdgeInsets.fromLTRB(24, 8, 24, 8) : null,
      actionsPadding: compact ? const EdgeInsets.fromLTRB(8, 0, 8, 8) : null,
      title: Text(
        title,
        style: AppText.title.copyWith(color: palette.ink, fontSize: 22),
      ),
      content: SingleChildScrollView(child: content),
      actions: actions,
    );
  }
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
      child: _PromptDialog(
        title: 'Allow installs',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: AppText.note.copyWith(color: palette.inkSoft)),
            if (_waiting) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                color: AppPalette.marker,
                backgroundColor: palette.soft,
              ),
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
            style: _primaryAction(context),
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
    final cleaner = _UpdateFileCleaner(apk);
    try {
      await updater.install(apk);
    } on Object {
      await cleaner.removeNow();
      rethrow;
    }
    cleaner.watch();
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

/// The one strong choice in a dialog: the marker yellow with ink on it. The
/// yellow is the same spot of colour as the wordmark rule, so the update is
/// the only action in the shell that glows.
ButtonStyle _primaryAction(BuildContext context) {
  return TextButton.styleFrom(
    // Black stays readable on the yellow in both themes.
    foregroundColor: const Color(0xFF000000),
    backgroundColor: AppPalette.marker,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    shape: const StadiumBorder(),
    textStyle: AppText.button,
  );
}

void _message(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Deletes the downloaded APK as soon as the Android installer closes.
///
/// A finished install restarts the app, so this observer never sees it: the
/// clean at start removes the file. When Android refuses the APK and the user
/// comes back, the file is stale, so it goes now. The cache then holds no
/// large file, even after a failed update.
class _UpdateFileCleaner with WidgetsBindingObserver {
  _UpdateFileCleaner(this.apk);

  final File apk;
  bool _watching = false;
  bool _removed = false;

  void watch() {
    if (_watching) return;
    _watching = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_watching) return;
    unawaited(removeNow());
  }

  Future<void> removeNow() async {
    if (_removed) return;
    _removed = true;
    if (_watching) {
      WidgetsBinding.instance.removeObserver(this);
      _watching = false;
    }
    try {
      final folder = apk.parent;
      if (await folder.exists()) {
        await folder.delete(recursive: true);
      } else if (await apk.exists()) {
        await apk.delete();
      }
    } on Object {
      // A cache clean is best effort.
    }
  }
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
      child: _PromptDialog(
        title: 'Getting the update',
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
              LinearProgressIndicator(
                value: value,
                color: AppPalette.marker,
                backgroundColor: palette.soft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
