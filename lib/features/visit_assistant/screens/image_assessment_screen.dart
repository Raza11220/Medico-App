import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';

class ImageAssessmentScreen extends StatelessWidget {
  const ImageAssessmentScreen(
    this.result,
    this.image, {
    this.observation,
    super.key,
  });
  final String? observation;
  final String result;
  final Uint8List image;
  @override
  Widget build(BuildContext context) => ScreenLayout('Image assessment', [
    Card(
      elevation: 0,
      color: const Color(0xffdff6f5),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your photo review',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'AI can misread a photo. It cannot confirm a diagnosis or assess urgency.',
            ),
          ],
        ),
      ),
    ),
    ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.memory(image, height: 160, fit: BoxFit.contain),
    ),
    if (observation != null)
      Card.outlined(
        color: Colors.white,
        child: ListTile(
          title: const Text('Photo observation'),
          subtitle: Text(observation!),
        ),
      ),
    Text(
      'Questions for your doctor',
      style: Theme.of(context).textTheme.titleLarge,
    ),
    Card.outlined(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SelectableText(result, style: const TextStyle(height: 1.5)),
      ),
    ),
    const Card.outlined(
      color: Colors.white,
      child: ListTile(
        title: Text('Skin specialist'),
        subtitle: Text(
          'Dermatologist',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
    ),
    FilledButton(
      onPressed: () =>
          pushScreen(context, const DoctorSearchScreen(initialQuery: 'dermat')),
      child: const Text('Find a dermatologist'),
    ),
    OutlinedButton(
      onPressed: () => Navigator.pop(context, true),
      child: const Text('Try another photo'),
    ),
    TextButton(
      onPressed: () => Navigator.pop(context, false),
      child: const Text('Edit symptoms'),
    ),
  ], keepFieldsMounted: true);
}
