import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../settings/settings_controller.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../theme/theme_style.dart';
import '../widgets/page_scroll.dart';
import '../widgets/screen_bar.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final settings = SettingsScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenBar(title: 'Settings'),
            Expanded(
              child: PageScroll(
                maxWidth: 680,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 44),
                children: [
                  _SectionLabel('Style'),
                  const SizedBox(height: 6),
                  for (final option in _styleOptions)
                    _ChoiceRow(
                      label: option.label,
                      note: option.note,
                      selected: settings.themeStyle == option.style,
                      onTap: () => settings.setThemeStyle(option.style),
                    ),
                  const SizedBox(height: 30),
                  _SectionLabel('Brightness'),
                  const SizedBox(height: 6),
                  for (final option in _themeOptions)
                    _ChoiceRow(
                      label: option.label,
                      note: option.note,
                      selected: settings.themeMode == option.mode,
                      onTap: () => settings.setThemeMode(option.mode),
                    ),
                  const SizedBox(height: 36),
                  _SectionLabel('About'),
                  const SizedBox(height: 20),
                  Text(
                    AppInfo.name,
                    style: AppText.title.copyWith(color: palette.ink),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppInfo.versionLabel.toUpperCase(),
                    style: AppText.label.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppInfo.summary,
                    style: AppText.body.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppInfo.privacy,
                    style: AppText.body.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 22),
                  Container(height: 1, color: palette.hairline),
                  const SizedBox(height: 18),
                  _InfoLine(label: 'Build', value: AppInfo.stack),
                  const SizedBox(height: 14),
                  _InfoLine(label: 'Type', value: AppInfo.credits),
                  const SizedBox(height: 28),
                  Text(
                    'MADE FOR PRINTS, NOT FEEDS',
                    style: AppText.label.copyWith(color: palette.inkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          style: AppText.label.copyWith(color: palette.inkSoft),
        ),
        const SizedBox(height: 9),
        Container(height: 1, color: palette.hairline),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(color: palette.inkSoft),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(value, style: AppText.value.copyWith(color: palette.ink)),
        ),
      ],
    );
  }
}

class _StyleOption {
  const _StyleOption(this.style, this.label, this.note);

  final ThemeStyle style;
  final String label;
  final String note;
}

const _styleOptions = <_StyleOption>[
  _StyleOption(
    ThemeStyle.paper,
    'Paper',
    'Warm paper, sharp corners',
  ),
  _StyleOption(
    ThemeStyle.mono,
    'Mono',
    'Pure black and white, soft corners',
  ),
];

class _ThemeOption {
  const _ThemeOption(this.mode, this.label, this.note);

  final ThemeMode mode;
  final String label;
  final String note;
}

const _themeOptions = <_ThemeOption>[
  _ThemeOption(ThemeMode.system, 'Auto', 'Follow the phone setting'),
  _ThemeOption(ThemeMode.light, 'Light', 'Light paper, dark ink'),
  _ThemeOption(ThemeMode.dark, 'Dark', 'Dark paper, light ink'),
];

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    const mark = 22.0;
    // A small squircle, not a circle: the mark keeps the shape language.
    final markRadius = corners.inside(16).clamp(4.0, 9.0);
    return Semantics(
      button: true,
      selected: selected,
      label: '$label setting',
      child: InkWell(
        onTap: onTap,
        borderRadius: corners.circular(corners.inside(4)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppText.value.copyWith(
                        color: palette.ink,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      note,
                      style: AppText.body.copyWith(
                        color: palette.inkSoft,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: mark,
                height: mark,
                decoration: ShapeDecoration(
                  shape: corners.shape(
                    markRadius,
                    BorderSide(
                      color: selected ? palette.ink : palette.hairline,
                    ),
                  ),
                  color: selected ? palette.ink : Colors.transparent,
                ),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  scale: selected ? 1 : 0.6,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: selected ? 1 : 0,
                    child: Icon(Icons.check, size: 14, color: palette.paper),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
