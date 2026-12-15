import 'package:material_ui/material_ui.dart';

import '../changelog.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'primary_button.dart';

/// Shows the changes of one or more releases after an update.
Future<void> showChangelogDialog(
  BuildContext context,
  List<ChangelogEntry> entries,
) {
  if (entries.isEmpty) return Future<void>.value();
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ChangelogDialog(entries: entries),
  );
}

/// A paper card with grouped changes and one close action. The list scrolls
/// inside the card, so a long changelog stays usable on a small screen.
class ChangelogDialog extends StatelessWidget {
  const ChangelogDialog({super.key, required this.entries});

  final List<ChangelogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final screen = MediaQuery.sizeOf(context);
    final latest = entries.first;
    final oldest = entries.last;
    final subtitle = entries.length == 1
        ? 'Version ${latest.version}'
        : 'Versions ${oldest.version} to ${latest.version}';
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 430,
          maxHeight: screen.height * 0.82,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: palette.paper,
            shape: corners.shape(corners.tile),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What\'s new',
                      style: AppText.title.copyWith(
                        color: palette.ink,
                        fontSize: 25,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppText.micro.copyWith(color: palette.inkSoft),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 2, 22, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < entries.length; index++) ...[
                        if (index > 0) ...[
                          const SizedBox(height: 18),
                          Divider(color: palette.hairline, height: 1),
                          const SizedBox(height: 18),
                        ],
                        _Entry(entry: entries[index]),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
                child: PrimaryButton(
                  label: 'Got it',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry});

  final ChangelogEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              entry.version.toUpperCase(),
              style: AppText.micro.copyWith(
                color: palette.inkSoft,
                letterSpacing: 1.8,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Container(height: 1, color: palette.hairline)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          entry.title,
          style: AppText.title.copyWith(
            color: palette.ink,
            fontSize: 18,
            letterSpacing: -0.3,
          ),
        ),
        for (final section in entry.sections) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: AppPalette.marker,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.ink.withValues(alpha: 0.2)),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                section.title.toUpperCase(),
                style: AppText.micro.copyWith(
                  color: palette.ink,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          for (final item in section.items)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 10),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.inkSoft,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: AppText.note.copyWith(
                        color: palette.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
