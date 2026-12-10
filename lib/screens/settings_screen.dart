import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../settings/settings_controller.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 44),
                children: [
                  _SectionLabel('Appearance'),
                  const SizedBox(height: 6),
                  for (final option in _themeOptions)
                    _ThemeRow(
                      option: option,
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
          child: Text(
            value,
            style: AppText.value.copyWith(color: palette.ink),
          ),
        ),
      ],
    );
  }
}

class _ThemeOption {
  const _ThemeOption(this.mode, this.label, this.note);

  final ThemeMode mode;
  final String label;
  final String note;
}

const _themeOptions = <_ThemeOption>[
  _ThemeOption(ThemeMode.system, 'Auto', 'Follow the phone setting'),
  _ThemeOption(ThemeMode.light, 'Light', 'Warm paper, dark ink'),
  _ThemeOption(ThemeMode.dark, 'Dark', 'Low light, soft ink'),
];

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ThemeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.label} theme',
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: AppText.value.copyWith(
                        color: palette.ink,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      option.note,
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
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: selected ? palette.ink : Colors.transparent,
                  border: Border.all(
                    color: selected ? palette.ink : palette.hairline,
                  ),
                ),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  scale: selected ? 1 : 0.6,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: selected ? 1 : 0,
                    child: Icon(
                      Icons.check,
                      size: 14,
                      color: palette.paper,
                    ),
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
