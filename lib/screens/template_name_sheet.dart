import 'package:material_ui/material_ui.dart';

import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';

/// What the template name sheet answered.
class TemplateNameResult {
  const TemplateNameResult.save(this.name) : delete = false;
  const TemplateNameResult.delete() : name = '', delete = true;

  final String name;
  final bool delete;
}

/// Asks for the name of a user template. It is used both to save a new
/// template and to rename one. A rename sheet also offers Delete.
///
/// Returns null when the sheet is closed with no answer.
Future<TemplateNameResult?> showTemplateNameSheet(
  BuildContext context, {
  required String title,
  required String actionLabel,
  String initialName = '',
  bool allowDelete = false,
}) {
  return showModalBottomSheet<TemplateNameResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _TemplateNameSheet(
      title: title,
      actionLabel: actionLabel,
      initialName: initialName,
      allowDelete: allowDelete,
    ),
  );
}

class _TemplateNameSheet extends StatefulWidget {
  const _TemplateNameSheet({
    required this.title,
    required this.actionLabel,
    required this.initialName,
    required this.allowDelete,
  });

  final String title;
  final String actionLabel;
  final String initialName;
  final bool allowDelete;

  @override
  State<_TemplateNameSheet> createState() => _TemplateNameSheetState();
}

class _TemplateNameSheetState extends State<_TemplateNameSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(TemplateNameResult.save(name));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final canSave = _name.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: SingleChildScrollView(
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
                    Text(
                      widget.title,
                      style: AppText.title.copyWith(
                        color: palette.ink,
                        fontSize: 22,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.allowDelete
                          ? 'Type a new name, or delete this template. Your '
                                'frame stays as it is.'
                          : 'Name this template. It keeps the design, paper, '
                                'border and shape, so a new photo needs no '
                                'edits.',
                      style: AppText.note.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('template-name-field'),
                      controller: _name,
                      autofocus: true,
                      maxLength: 32,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submit(),
                      style: AppText.body.copyWith(
                        color: palette.ink,
                        fontSize: 16,
                      ),
                      cursorColor: palette.ink,
                      decoration: InputDecoration(
                        hintText: 'Template name',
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
                          borderSide: BorderSide(
                            color: palette.ink,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.allowDelete) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextAction(
                              label: 'Delete',
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pop(const TemplateNameResult.delete()),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryButton(
                              label: widget.actionLabel,
                              onPressed: canSave ? _submit : null,
                              compact: true,
                            ),
                          ),
                        ],
                      ),
                    ] else
                      PrimaryButton(
                        label: widget.actionLabel,
                        onPressed: canSave ? _submit : null,
                        compact: true,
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
