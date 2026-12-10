import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

import '../frames/frame_template.dart';
import '../frames/templates.dart';
import '../services/frame_exporter.dart';
import '../services/photo_session.dart';
import '../theme/app_theme.dart';
import '../widgets/frame_preview.dart';
import '../widgets/metadata_table.dart';
import '../widgets/primary_button.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.photoPath,
    this.loader = const PhotoSessionLoader(),
  });

  final String photoPath;

  /// Loads the photo. Replaced in render tests with a preloaded session.
  final PhotoSessionLoader loader;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  PhotoSession? _session;
  String? _error;
  bool _exporting = false;
  ExportResult? _lastExport;
  FrameTemplate _template = paperTemplate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final session = await widget.loader.load(widget.photoPath);
      if (!mounted) {
        session.dispose();
        return;
      }
      setState(() => _session = session);
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = 'This photo could not be opened.\n$error');
      }
    }
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final session = _session;
    if (session == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final result = await const FrameExporter().export(
        photoPath: session.path,
        template: _template,
        caption: session.caption,
      );
      await Gal.putImageBytes(
        result.bytes,
        name: 'exifframe_${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!mounted) return;
      setState(() => _lastExport = result);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Saved to Photos · ${result.pixelLabel} px'),
            action: SnackBarAction(
              label: 'OPEN',
              onPressed: () => Gal.open(),
            ),
          ),
        );
    } on GalException catch (error) {
      _showMessage(
        error.type == GalExceptionType.permissionDenied
            ? 'ExifFrame needs permission to add photos. Allow it in Settings, then try again.'
            : 'The photo could not be saved. ${error.type.name}',
      );
    } on Object catch (error) {
      _showMessage('The frame could not be rendered. $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _bar(),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _bar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
      // A stack keeps the template name centred on the screen, not on the
      // space left between the back button and the export action.
      child: SizedBox(
        height: 52,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 20),
                color: AppColors.ink,
                tooltip: 'Back',
              ),
            ),
            Center(
              child: Text(
                _template.name.toUpperCase(),
                style: AppText.label.copyWith(color: AppColors.ink),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextAction(
                label: 'Export',
                onPressed: _session == null ? null : _export,
                busy: _exporting,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final error = _error;
    if (error != null) {
      return _centred(
        title: 'No frame yet',
        body: error,
        action: TextAction(
          label: 'Choose another photo',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final session = _session;
    if (session == null) {
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.4),
        ),
      );
    }

    final exif = session.exif;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FramePreview(
            photo: session.preview,
            caption: session.caption,
            template: _template,
          ),
          const SizedBox(height: 30),
          SectionHeader(
            label: 'Template',
            trailing: frameTemplates.length > 1
                ? '${frameTemplates.length} styles'
                : null,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final template in frameTemplates)
                _TemplateChip(
                  template: template,
                  selected: template.id == _template.id,
                  onTap: () => setState(() => _template = template),
                ),
            ],
          ),
          const SizedBox(height: 30),
          SectionHeader(
            label: 'Metadata',
            trailing: exif.hasMetadata
                ? '${exif.tagCount} tags read'
                : 'none found',
          ),
          MetadataTable(exif: exif),
          if (!exif.hasMetadata) ...[
            const SizedBox(height: 14),
            const Text(
              'This file has no EXIF block. Some apps and chat apps remove it '
              'when they send a photo. Try the original file from the camera.',
              style: AppText.body,
            ),
          ],
          const SizedBox(height: 30),
          PrimaryButton(
            label: 'Save to Photos',
            onPressed: _export,
            busy: _exporting,
            busyLabel: 'Rendering',
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _lastExport == null
                  ? 'PNG · FULL RESOLUTION'
                  : 'LAST SAVE · ${_lastExport!.pixelLabel} PX',
              style: AppText.label,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _centred({
    required String title,
    required String body,
    required Widget action,
  }) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: 12),
          Text(body, style: AppText.body),
          const SizedBox(height: 20),
          action,
        ],
      ),
    );
  }
}

class _TemplateChip extends StatelessWidget {
  const _TemplateChip({
    required this.template,
    required this.selected,
    required this.onTap,
  });

  final FrameTemplate template;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${template.name} template',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          decoration: BoxDecoration(
            color: selected ? AppColors.ink : Colors.transparent,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.hairline,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A tiny frame: paper with a photo block on top.
              Container(
                width: 14,
                height: 18,
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
                decoration: BoxDecoration(
                  color: template.paper,
                  border: Border.all(
                    color: selected
                        ? AppColors.surface.withValues(alpha: 0.45)
                        : AppColors.hairline,
                  ),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: double.infinity,
                    height: 9,
                    child: ColoredBox(
                      color: AppColors.ink.withValues(
                        alpha: selected ? 0.55 : 0.35,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                template.name.toUpperCase(),
                style: AppText.button.copyWith(
                  color: selected ? AppColors.surface : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
