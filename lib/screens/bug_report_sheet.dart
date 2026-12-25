import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/bug_report.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';

/// Opens the bug report sheet. The report goes by email or to GitHub Issues.
Future<void> showBugReportSheet(
  BuildContext context, {
  BugReportLauncher launch = openBugReportUri,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _BugReportSheet(launch: launch),
  );
}

class _BugReportSheet extends StatefulWidget {
  const _BugReportSheet({required this.launch});

  final BugReportLauncher launch;

  @override
  State<_BugReportSheet> createState() => _BugReportSheetState();
}

class _BugReportSheetState extends State<_BugReportSheet> {
  final TextEditingController _description = TextEditingController();
  late final Future<String> _loadedDiagnostics;
  String _diagnostics = '${AppInfo.name} ${AppInfo.versionLabel}';
  String? _notice;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadedDiagnostics = BugReport.diagnostics();
    _readDiagnostics();
  }

  Future<void> _readDiagnostics() async {
    final value = await _loadedDiagnostics;
    if (!mounted) return;
    setState(() => _diagnostics = value);
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _send({required bool byEmail}) async {
    final description = _description.text.trim();
    if (description.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _notice = null;
    });
    final diagnostics = await _loadedDiagnostics;
    if (!mounted) return;
    final uri = byEmail
        ? BugReport.emailUri(description: description, diagnostics: diagnostics)
        : BugReport.githubUri(
            description: description,
            diagnostics: diagnostics,
          );
    final opened = await widget.launch(uri);
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
      return;
    }
    // No mail app or browser took the link. Keep the words in the clipboard,
    // so the user can paste them into a message without typing them again.
    final text = byEmail
        ? '${BugReport.subject}\n\n'
              '${BugReport.body(description: description, diagnostics: diagnostics)}'
        : uri.toString();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      _sending = false;
      _notice = 'No app could open the report. It is copied to the clipboard.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final canSend = _description.text.trim().isNotEmpty && !_sending;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: SingleChildScrollView(
            child: DecoratedBox(
              key: const Key('bug-report-sheet'),
              decoration: ShapeDecoration(
                color: palette.paper,
                shape: corners.shape(corners.radius),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Report a bug',
                      style: AppText.title.copyWith(
                        color: palette.ink,
                        fontSize: 22,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Say what went wrong and what you did just before it. '
                      'The report goes to the maker with the app version and '
                      'phone details below.',
                      style: AppText.note.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('bug-report-field'),
                      controller: _description,
                      autofocus: true,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      style: AppText.body.copyWith(
                        color: palette.ink,
                        fontSize: 16,
                      ),
                      cursorColor: palette.ink,
                      decoration: InputDecoration(
                        hintText: 'What went wrong?',
                        hintStyle: AppText.body.copyWith(
                          color: palette.inkSoft.withValues(alpha: 0.7),
                        ),
                        filled: true,
                        fillColor: palette.soft,
                        counterText: '',
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: palette.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: palette.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: palette.ink,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'INCLUDED: $_diagnostics',
                      style: AppText.micro.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Send by email',
                      onPressed: canSend ? () => _send(byEmail: true) : null,
                      busy: _sending,
                      compact: true,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextAction(
                        label: 'Open a GitHub issue',
                        onPressed: canSend ? () => _send(byEmail: false) : null,
                      ),
                    ),
                    if (_notice != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _notice!,
                        key: const Key('bug-report-notice'),
                        textAlign: TextAlign.center,
                        style: AppText.note.copyWith(color: palette.inkSoft),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
