import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../settings/settings_controller.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../theme/theme_style.dart';
import '../widgets/page_scroll.dart';
import '../widgets/pressable.dart';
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
            const ScreenBar(eyebrow: 'App', title: 'Settings'),
            Expanded(
              child: PageScroll(
                maxWidth: 620,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                children: [
                  const _SectionLabel('Style'),
                  for (final option in _styleOptions)
                    _ChoiceRow(
                      label: option.label,
                      note: option.note,
                      selected: settings.themeStyle == option.style,
                      onTap: () => settings.setThemeStyle(option.style),
                    ),
                  const SizedBox(height: 28),
                  const _SectionLabel('Brightness'),
                  for (final option in _themeOptions)
                    _ChoiceRow(
                      label: option.label,
                      note: option.note,
                      selected: settings.themeMode == option.mode,
                      onTap: () => settings.setThemeMode(option.mode),
                    ),
                  const SizedBox(height: 32),
                  const _SectionLabel('About'),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          AppInfo.name,
                          style: AppText.title.copyWith(
                            color: palette.ink,
                            fontSize: 22,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          AppInfo.versionLabel.toUpperCase(),
                          style: AppText.micro.copyWith(
                            color: palette.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppInfo.summary,
                    style: AppText.note.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppInfo.privacy,
                    style: AppText.note.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 22),
                  _InfoLine(label: 'Build', value: AppInfo.stack),
                  const SizedBox(height: 12),
                  _InfoLine(label: 'Type', value: AppInfo.credits),
                  const SizedBox(height: 26),
                  Text(
                    'MADE FOR PRINTS, NOT FEEDS',
                    style: AppText.micro.copyWith(color: palette.inkSoft),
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

/// A section name in the page type, not a rule between blocks.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: AppText.title.copyWith(
          color: palette.ink,
          fontSize: 20,
          letterSpacing: -0.4,
        ),
      ),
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
          width: 58,
          child: Text(
            label.toUpperCase(),
            style: AppText.micro.copyWith(color: palette.inkSoft),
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
    ThemeStyle.mono,
    'Mono',
    'Black and white, continuous corners',
  ),
  _StyleOption(
    ThemeStyle.paper,
    'Paper',
    'Warm paper, sharp corners',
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

/// One choice. The whole row is the button: a quiet fill when it is not picked
/// and ink when it is, with a check on the right.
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
    final foreground = selected ? palette.paper : palette.ink;
    final secondary = selected
        ? palette.paper.withValues(alpha: 0.72)
        : palette.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label setting',
      child: Pressable(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              customBorder: corners.shape(corners.tile),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                decoration: ShapeDecoration(
                  color: selected ? palette.ink : palette.soft,
                  shape: corners.shape(corners.tile),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: AppText.weight(
                              AppText.value,
                              500,
                            ).copyWith(color: foreground, fontSize: 15),
                            child: Text(label),
                          ),
                          const SizedBox(height: 3),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: AppText.body.copyWith(
                              color: secondary,
                              fontSize: 12.5,
                            ),
                            child: Text(note),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: selected ? 1 : 0,
                      child: Icon(Icons.check, size: 20, color: palette.paper),
                    ),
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
