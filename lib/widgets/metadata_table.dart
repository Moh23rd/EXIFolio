import 'package:material_ui/material_ui.dart';

import '../models/photo_exif.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// The parsed EXIF fields, set as a quiet label and value list.
class MetadataTable extends StatelessWidget {
  const MetadataTable({super.key, required this.exif});

  final PhotoExif exif;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fields = exif.fields;
    return Column(
      children: [
        for (var index = 0; index < fields.length; index++) ...[
          if (index > 0)
            Divider(height: 1, thickness: 1, color: palette.hairline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 116,
                  child: Text(
                    fields[index].label.toUpperCase(),
                    style: AppText.label.copyWith(color: palette.inkSoft),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    fields[index].value ?? '—',
                    style: AppText.value.copyWith(
                      color: fields[index].value == null
                          ? palette.inkSoft
                          : palette.ink,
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

/// A section title with a hairline, used above the template and metadata blocks.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label.copyWith(color: palette.inkSoft),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  trailing!.toUpperCase(),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(color: palette.inkSoft),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 9),
        Container(height: 1, color: palette.hairline),
      ],
    );
  }
}
