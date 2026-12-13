import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/visit_assistant/screens/review_photo_screen.dart';

class SkinPhotoScreen extends StatelessWidget {
  const SkinPhotoScreen({super.key});
  @override
  Widget build(BuildContext context) => ScreenLayout('Check a skin photo', [
    const Icon(Icons.add_a_photo_outlined, size: 72, color: Color(0xFF00A5B4)),
    Text(
      'Add a photo for your visit',
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    const Text(
      'Use even lighting and keep the area in focus. Avoid faces, identifying details and private documents. Choose a JPEG up to 1.8 MB.',
    ),
    for (final source in ImageSource.values)
      AsyncButton(
        source == ImageSource.camera ? 'Take a photo' : 'Choose a JPEG',
        () async {
          final file = await ImagePicker().pickImage(
            source: source,
            maxWidth: 1024,
            imageQuality: 76,
          );
          if (file == null) return;
          final data = await file.readAsBytes();
          if (data.length > 1800000 ||
              data.length < 3 ||
              data[0] != 255 ||
              data[1] != 216) {
            throw StateError('Choose a JPEG up to 1.8 MB.');
          }
          if (!context.mounted) return;
          final accepted = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => ReviewPhotoScreen(data)),
          );
          if (accepted == true && context.mounted) Navigator.pop(context, data);
        },
      ),
    const Text(
      'The photo stays on this device until you consent and submit your request.',
    ),
  ]);
}
