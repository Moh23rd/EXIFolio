import 'package:material_ui/material_ui.dart';

import '../models/photo_exif.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// The parsed EXIF fields, set as a quiet label and value list. Space does the
/// work; there are no rules between the rows.
class MetadataTable extends StatelessWidget {
  const MetadataTable({super.key, required this.exif});

  final PhotoExif exif;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fields = exif.fields;
    return Column(
      children: [
        for (final field in fields)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    field.label.toUpperCase(),
                    style: AppText.micro.copyWith(color: palette.inkSoft),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    field.value ?? '—',
                    style: AppText.value.copyWith(
                      color: field.value == null
                          ? palette.inkSoft
                          : palette.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A section title, used above the template and metadata blocks. The trailing
/// note sits on the right edge of the column. No rule: the space below the
/// title separates the block.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label.copyWith(color: palette.ink),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            Text(
              trailing!.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}
