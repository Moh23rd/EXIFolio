import 'package:material_ui/material_ui.dart';

import '../services/photo_importer.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import 'editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _picking = false;

  Future<void> _choosePhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await const PhotoImporter().pickFromGallery();
      if (!mounted || path == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => EditorScreen(photoPath: path),
        ),
      );
    } on PhotoImportException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ExifFrame', style: AppText.wordmark),
              const Spacer(flex: 3),
              const Text(
                'Put the story\nbehind the photo\nin the frame.',
                style: AppText.display,
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose a photo. ExifFrame reads the camera, lens, settings, '
                'date and place, then sets them in a paper frame you can post.',
                style: AppText.body,
              ),
              const Spacer(flex: 2),
              PrimaryButton(
                label: 'Choose a photo',
                onPressed: _choosePhoto,
                busy: _picking,
                busyLabel: 'Opening',
              ),
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('JPG · PNG · HEIC', style: AppText.label),
                  Text('STAYS ON YOUR PHONE', style: AppText.label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
