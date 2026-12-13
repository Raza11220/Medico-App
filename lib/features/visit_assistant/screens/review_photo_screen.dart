import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ReviewPhotoScreen extends StatelessWidget {
  const ReviewPhotoScreen(this.image, {super.key});
  final Uint8List image;
  @override
  Widget build(BuildContext context) => ScreenLayout('Review your photo', [
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.memory(image, height: 320, fit: BoxFit.contain),
    ),
    const Text(
      'Check that the photo is clear and contains no identifying details. You can still remove it before submitting.',
    ),
    FilledButton(
      onPressed: () => Navigator.pop(context, true),
      child: const Text('Use this photo'),
    ),
    OutlinedButton(
      onPressed: () => Navigator.pop(context, false),
      child: const Text('Choose another photo'),
    ),
  ]);
}
