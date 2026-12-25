import 'package:shared_preferences/shared_preferences.dart';

import 'app_info.dart';
import 'services/app_updater.dart';

/// One labelled group of changes in a release.
class ChangelogSection {
  const ChangelogSection(this.title, this.items);

  final String title;
  final List<String> items;
}

/// The user-facing changes of one release.
class ChangelogEntry {
  const ChangelogEntry({
    required this.version,
    required this.title,
    required this.sections,
  });

  final String version;
  final String title;
  final List<ChangelogSection> sections;
}

/// The recent releases, newest first. The What's new popup shows the entries
/// newer than the version the user had before the update.
const List<ChangelogEntry> changelogEntries = [
  ChangelogEntry(
    version: '1.0.6',
    title: 'Saved templates, a border slider and bug reports',
    sections: [
      ChangelogSection('New', [
        'Save your own templates: set up a frame, tap the bookmark button '
            'at the top of the editor, and type a name. Your template sits '
            'first in the Templates tab, ready for the next photo. Long press '
            'it to rename or delete it.',
        'A Border slider in the Layout tab sets the paper around the photo '
            'from 0% to 28% on every design. One drag is one undo step.',
        'Report a bug from Settings: type what went wrong, then send the '
            'report by email or open a GitHub issue. The report adds the app '
            'version and phone details.',
      ]),
    ],
  ),
  ChangelogEntry(
    version: '1.0.5',
    title: 'Unsaved work comes back, and the keyboard stays open',
    sections: [
      ChangelogSection('New', [
        'Unsaved frames now come back: if Android closes EXIFolio in the '
            'background, open it again and the frame, photo and edits return. '
            'The reminder notification opens the same frame.',
        'The Editorial design has a new look: a clean white print with the '
            'camera name and settings in two lines.',
      ]),
      ChangelogSection('Fixed', [
        'Reminders arrive on time in Deep Doze: the one-hour alarm is now '
            'exact.',
        'The keyboard no longer closes when you tap a field in Photo details '
            'on tall screens.',
        'A reminder that finishes scheduling after you save or come back is '
            'cancelled.',
      ]),
    ],
  ),
  ChangelogEntry(
    version: '1.0.4',
    title: 'Reminders for unsaved work, and a look at what changed',
    sections: [
      ChangelogSection('New', [
        'A Notifications switch in Settings. Turn it on to get one reminder '
            'after you leave a frame unsaved in the editor.',
        'A small question mark in Settings explains what the reminder is and '
            'when it arrives.',
        'A What\'s new popup after an update lists recent changes, new '
            'features and bug fixes.',
      ]),
      ChangelogSection('Fixed', [
        'A reminder stops when the app closes, so it never asks you to return '
            'to work that is gone.',
        'Undoing to the saved frame, or dragging the paper back to its saved '
            'colour, no longer counts as unsaved work.',
        'The What\'s new popup covers skipped versions, and opens only when the '
            'home page is ready.',
        'Settings turns Notifications off when Android blocks reminders.',
      ]),
    ],
  ),
  ChangelogEntry(
    version: '1.0.3',
    title: 'Handwritten joins the frame',
    sections: [
      ChangelogSection('New', [
        'Handwritten design: a warm white print with an editable pen caption '
            'and a script signature.',
      ]),
      ChangelogSection('Fixed', [
        'Use the file restores the line from the photo, and text sheets start '
            'from what the frame shows.',
        'A text box no longer moves the Handwritten signature, and the Content '
            'tab hides controls this design does not use.',
        'Remove data locks Save while the next photo opens, and Details shows '
            'No EXIF after you clear every field.',
        'The Hex field follows the colour sliders, the maker pill opens at '
            'the same pull that shows LET GO, and the maker page keeps its '
            'sections after rotation.',
      ]),
    ],
  ),
  ChangelogEntry(
    version: '1.0.2',
    title: 'Updates install again, and the cache stays small',
    sections: [
      ChangelogSection('New', [
        'The updater takes the APK that fits the phone processor and deletes '
            'the downloaded APK after install.',
      ]),
      ChangelogSection('Fixed', [
        'Android no longer refuses an update as a downgrade.',
        'The update prompt waits when another screen is open, and the home '
            'page fits in landscape.',
      ]),
    ],
  ),
];

/// Reads and saves the last version whose What's new popup was shown.
class ChangelogStore {
  const ChangelogStore._();

  static const seenVersionKey = 'changelog_seen_version';

  /// Versions before the changelog popup existed. A phone that already has
  /// app data from one of these gets every entry since [legacyVersion], so a
  /// skipped release is never missing from the popup.
  static const legacyVersion = '1.0.0';

  /// Preferences written by older EXIFolio versions. Their presence marks an
  /// existing install, not a fresh one.
  static const _existingKeys = {
    'theme_mode',
    'guide_seen',
    'favourite_templates',
    'maker_photos',
  };

  static String _markerFor(String version, int release) =>
      release > 0 ? '$version+$release' : version;

  static (String, int) _parseMarker(String value) {
    final plus = value.indexOf('+');
    if (plus < 0) return (value, 0);
    final release = int.tryParse(value.substring(plus + 1));
    return (value.substring(0, plus), release ?? 0);
  }

  /// The changelog entries to show after an update, newest first. It does not
  /// mark a pending popup as seen: [markSeen] does that when the popup opens,
  /// so a process that dies before then shows the popup again next time.
  ///
  /// A fresh install stores the current build and shows nothing. An existing
  /// install without a marker gets every entry since [legacyVersion]. A
  /// same-version rebuild with a newer CI build gets the current entry.
  static Future<List<ChangelogEntry>> pending({
    String? currentVersion,
    int? currentRelease,
  }) async {
    final current = currentVersion ?? AppInfo.version;
    final release = currentRelease ?? AppInfo.release;
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentMarker = _markerFor(current, release);
      final storedRaw = prefs.getString(seenVersionKey);
      if (storedRaw == null) {
        final existing = prefs.getKeys().any(_existingKeys.contains);
        await prefs.setString(seenVersionKey, currentMarker);
        if (!existing) return const [];
        return entriesForUpdate(legacyVersion, current);
      }
      final (storedVersion, storedRelease) = _parseMarker(storedRaw);
      if (storedVersion == current) {
        if (release > storedRelease) {
          return [
            for (final entry in changelogEntries)
              if (entry.version == current) entry,
          ];
        }
        return const [];
      }
      if (!isNewerVersion(current, storedVersion)) {
        await prefs.setString(seenVersionKey, currentMarker);
        return const [];
      }
      return entriesForUpdate(storedVersion, current);
    } on Object {
      // A missing plugin or broken preference never blocks the home page.
      return const [];
    }
  }

  /// Stores the current build as seen. Call this when the popup opens.
  static Future<void> markSeen({
    String? currentVersion,
    int? currentRelease,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        seenVersionKey,
        _markerFor(
          currentVersion ?? AppInfo.version,
          currentRelease ?? AppInfo.release,
        ),
      );
    } on Object {
      // A broken preference only means the popup may show again.
    }
  }

  /// Entries newer than [from] and no newer than [to], newest first.
  static List<ChangelogEntry> entriesForUpdate(String from, String to) => [
    for (final entry in changelogEntries)
      if (isNewerVersion(entry.version, from) &&
          !isNewerVersion(entry.version, to))
        entry,
  ];
}
