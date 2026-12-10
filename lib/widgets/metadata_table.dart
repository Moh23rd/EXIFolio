import 'package:material_ui/material_ui.dart';

import '../models/photo_exif.dart';
import '../theme/app_theme.dart';

/// The parsed EXIF fields, set as a quiet label and value list.
class MetadataTable extends StatelessWidget {
  const MetadataTable({super.key, required this.exif});

  final PhotoExif exif;

  @override
  Widget build(BuildContext context) {
    final fields = exif.fields;
    return Column(
      children: [
        for (var index = 0; index < fields.length; index++) ...[
          if (index > 0)
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.hairline,
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 116,
                  child: Text(
                    fields[index].label.toUpperCase(),
                    style: AppText.label,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    fields[index].value ?? '—',
                    style: AppText.value.copyWith(
                      color: fields[index].value == null
                          ? AppColors.inkSoft
                          : AppColors.ink,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(label.toUpperCase(), style: AppText.label),
            const Spacer(),
            if (trailing != null)
              Text(trailing!.toUpperCase(), style: AppText.label),
          ],
        ),
        const SizedBox(height: 9),
        Container(height: 1, color: AppColors.hairline),
      ],
    );
  }
}
