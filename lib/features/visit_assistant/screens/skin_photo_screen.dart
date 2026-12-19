import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/visit_assistant/screens/review_photo_screen.dart';
import 'package:medico/features/visit_assistant/services/visit_photo.dart';

class SkinPhotoScreen extends StatefulWidget {
  const SkinPhotoScreen({super.key, this.notes = ''});
  final String notes;
  @override
  State<SkinPhotoScreen> createState() => _SkinPhotoScreenState();
}

class _SkinPhotoScreenState extends State<SkinPhotoScreen> {
  bool busy = false;
  Future<void> _choose(ImageSource source) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await pickVisitPhoto(source);
      if (bytes == null || !mounted) return;
      await pushScreen(context, ReviewPhotoScreen(bytes, notes: widget.notes));
    } on StateError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Could not open the photo. Check permissions or choose another JPEG.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Check a skin photo', [
    Text(
      'A clearer next step',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text('Choose a photo of a visible skin concern.'),
    const Card.outlined(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: Color(0xffdef6f5),
              child: Icon(
                Icons.photo_camera_outlined,
                size: 36,
                color: AppColors.teal,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Take a clear, well-lit photo',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ),
    if (!isWindowsDesktop)
      FilledButton(
        onPressed: busy ? null : () => _choose(ImageSource.camera),
        child: const Text('Take a photo'),
      ),
    OutlinedButton(
      onPressed: busy ? null : () => _choose(ImageSource.gallery),
      child: Text(isWindowsDesktop ? 'Choose a JPEG' : 'Choose from gallery'),
    ),
    const Card(
      elevation: 0,
      color: Color(0xffe3f2ff),
      child: ListTile(
        title: Text('For visible skin concerns only'),
        subtitle: Text(
          'A photo cannot confirm a diagnosis. You can prepare questions for a dermatologist.',
        ),
      ),
    ),
    const Text(
      'Use a JPEG up to 1.8 MB. Avoid faces, identifying details and private documents.',
    ),
    const Text(
      'Your photo stays on this device until you consent and submit it.',
    ),
  ], keepFieldsMounted: true);
}
