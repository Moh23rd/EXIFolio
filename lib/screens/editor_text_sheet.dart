import 'package:material_ui/material_ui.dart';

import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';

/// The lines of a frame the user can type over.
enum EditorTextField {
  headline('Headline', 'The place, or a title'),
  details('Caption', 'Camera, lens, settings'),
  date('Date', 'The date line'),
  signature('Signature', 'Your name or a mark'),
  textBox('Text box', 'A note under the caption');

  const EditorTextField(this.label, this.hint);

  final String label;
  final String hint;
}

/// Asks for one line of frame text.
///
/// Returns the typed text, an empty string when the user clears the line, or
/// null when the sheet is closed. A cleared line falls back to the file, so an
/// empty string and a null are different answers.
Future<String?> showEditorTextSheet(
  BuildContext context, {
  required EditorTextField field,
  required String? value,
  required String fromFile,
  bool fromTemplate = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _TextSheet(
      field: field,
      value: value,
      fromFile: fromFile,
      fromTemplate: fromTemplate,
    ),
  );
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.field,
    required this.value,
    required this.fromFile,
    required this.fromTemplate,
  });

  final EditorTextField field;
  final String? value;
  final String fromFile;

  /// True when [fromFile] is the template's own caption, not a file field.
  final bool fromTemplate;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final multiline =
        widget.field == EditorTextField.textBox ||
        widget.field == EditorTextField.details;
    final fromFile =
        widget.field != EditorTextField.signature &&
        widget.field != EditorTextField.textBox;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: DecoratedBox(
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.field.label,
                          style: AppText.title.copyWith(
                            color: palette.ink,
                            fontSize: 22,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      if (fromFile)
                        Text(
                          widget.fromTemplate
                              ? 'TEMPLATE CAPTION'
                              : 'FROM THE FILE',
                          style: AppText.micro.copyWith(color: palette.inkSoft),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.fromFile.isNotEmpty
                        ? widget.fromFile
                        : fromFile
                        ? 'Nothing in the file. Type a line.'
                        : widget.field.hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.note.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _controller,
                    autofocus: true,
                    minLines: multiline ? 2 : 1,
                    maxLines: multiline ? 5 : 1,
                    maxLength: widget.field == EditorTextField.textBox
                        ? 180
                        : 90,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.body.copyWith(
                      color: palette.ink,
                      fontSize: 16,
                    ),
                    cursorColor: palette.ink,
                    decoration: InputDecoration(
                      hintText: widget.field.hint,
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
                        borderSide: BorderSide(color: palette.ink, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextAction(
                          label: fromFile && !widget.fromTemplate
                              ? 'Use the file'
                              : 'Clear',
                          onPressed: () => Navigator.of(context).pop(''),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Save',
                          onPressed: () =>
                              Navigator.of(context).pop(_controller.text),
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
