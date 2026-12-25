import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The screen a guide step belongs to.
enum GuideScreen { home, editor }

/// One stop in the first-run tour. A step without an [action] waits for the
/// Next button; a step with one moves on when the user does that thing.
///
/// [tab] is the editor panel the step talks about. The editor opens it when
/// the step starts, so the words and the picture always agree.
@immutable
class GuideStep {
  const GuideStep({
    required this.id,
    required this.screen,
    required this.target,
    required this.title,
    required this.body,
    this.action,
    this.tab,
  });

  final String id;
  final GuideScreen screen;

  /// The name of the widget to light up; each screen maps it to a key.
  final String target;

  final String title;
  final String body;

  /// The tap that moves the tour on, or null for the Next button.
  final String? action;

  /// The editor tab to show, by index.
  final int? tab;
}

/// The first-run tour, in order.
///
/// It starts on the home page, walks through the editor tabs and ends on the
/// bottom bar. The list is short on purpose: one idea per step, and the user
/// moves it with the action the step asks for.
const List<GuideStep> guideSteps = [
  GuideStep(
    id: 'home-choose',
    screen: GuideScreen.home,
    target: 'home-choose',
    title: 'Start with a photo',
    body:
        'Pick any photo on your phone. EXIFolio reads its file and sets it in '
        'a paper frame.',
    action: 'choose-photo',
  ),
  GuideStep(
    id: 'editor-preview',
    screen: GuideScreen.editor,
    target: 'editor-preview',
    title: 'This is your frame',
    body: 'The frame stays in place. Every change you make shows here at once.',
  ),
  GuideStep(
    id: 'editor-tabs',
    screen: GuideScreen.editor,
    target: 'editor-tabs',
    title: 'Four tools',
    body:
        'Templates, Layout, Content and Colour. Tap a tab to open its '
        'controls under the frame.',
    action: 'tab',
  ),
  GuideStep(
    id: 'editor-templates',
    screen: GuideScreen.editor,
    target: 'editor-panel',
    title: 'Pick a design',
    body: 'Each card is your own photo in that frame. Tap one to try it.',
    action: 'template',
    tab: 0,
  ),
  GuideStep(
    id: 'editor-favourite',
    screen: GuideScreen.editor,
    target: 'editor-panel',
    title: 'Pin a favourite',
    body:
        'Press and hold a design to pin it to the top. You can pin more '
        'than one.',
    tab: 0,
  ),
  GuideStep(
    id: 'editor-layout',
    screen: GuideScreen.editor,
    target: 'editor-panel',
    title: 'Place the details',
    body:
        'Put the caption outside or inside the photo. Add a mark, set the '
        'aspect ratio, edit the photo details and adjust the border.',
    tab: 1,
  ),
  GuideStep(
    id: 'editor-content',
    screen: GuideScreen.editor,
    target: 'editor-panel',
    title: 'Type over the lines',
    body:
        'Tap any line to change it. You can also add a signature or a text '
        'box of your own.',
    tab: 2,
  ),
  GuideStep(
    id: 'editor-colour',
    screen: GuideScreen.editor,
    target: 'editor-panel',
    title: 'Set the paper',
    body:
        'Pick a colour for the border, or make it a soft blur. Adaptive '
        'takes the photo colours; tap one, or type a hex code of your own.',
    tab: 3,
  ),
  GuideStep(
    id: 'editor-actions',
    screen: GuideScreen.editor,
    target: 'editor-actions',
    title: 'Finish the frame',
    body:
        'Undo a change, open the full preview, reset, share, or save the '
        'frame to Photos.',
    action: 'bottom',
  ),
];

/// Runs the first-run tour and remembers that it is done.
///
/// The tour shows once, on a new install. Skip and the last step both count as
/// done, so it does not come back on the next start. The settings page can
/// start it again.
class GuideController extends ChangeNotifier {
  GuideController({bool? seen}) : _seen = seen ?? true;

  static const _seenKey = 'guide_seen';

  /// False until the saved answer is read. A missing plugin keeps the guide
  /// off, so the app always starts and tests stay clean.
  bool _loaded = false;

  bool _seen;

  /// -1 when no step is open.
  int _index = -1;

  bool get isActive =>
      _loaded && !_seen && _index >= 0 && _index < guideSteps.length;

  bool get isLast => _index >= guideSteps.length - 1;

  GuideStep? get current =>
      _index >= 0 && _index < guideSteps.length ? guideSteps[_index] : null;

  int get stepNumber => _index + 1;

  int get stepCount => guideSteps.length;

  /// Reads the saved answer, then opens the tour on a new install.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool(_seenKey) ?? false;
      // Let the cold-start page finish before the tour asks for attention.
      if (!seen) await Future<void>.delayed(const Duration(milliseconds: 650));
      _seen = seen;
      _loaded = true;
      if (!_seen) _index = 0;
      notifyListeners();
    } on Object {
      // Keep the guide off.
      _loaded = false;
      _index = -1;
    }
  }

  /// Moves on when the user does the tap the current step asks for.
  void tapped(String action) {
    final step = current;
    if (!isActive || step == null || step.action != action) return;
    next();
  }

  void next() {
    if (!isActive) return;
    if (isLast) {
      finish();
      return;
    }
    _index++;
    notifyListeners();
  }

  void skip() => finish();

  void finish() {
    if (_seen && _index < 0) return;
    _seen = true;
    _index = -1;
    notifyListeners();
    _save(true);
  }

  /// Opens the tour again from the start.
  void replay() {
    _seen = false;
    _loaded = true;
    _index = 0;
    notifyListeners();
    _save(false);
  }

  Future<void> _save(bool seen) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (seen) {
        await prefs.setBool(_seenKey, true);
      } else {
        await prefs.remove(_seenKey);
      }
    } on Object {
      // The tour still ran; it may show once more next time.
    }
  }
}

/// Makes the controller reachable from any screen.
class GuideScope extends InheritedNotifier<GuideController> {
  const GuideScope({
    super.key,
    required GuideController controller,
    required super.child,
  }) : super(notifier: controller);

  static GuideController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GuideScope>()?.notifier;
  }
}
