import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';

class ImageAssessmentScreen extends StatelessWidget {
  const ImageAssessmentScreen(this.result, this.image, {super.key});
  final String result;
  final Uint8List image;
  @override
  Widget build(BuildContext context) => ScreenLayout('Image assessment', [
    Image.memory(image, height: 200, fit: BoxFit.contain),
    Text(
      'Questions for your doctor',
      style: Theme.of(context).textTheme.titleLarge,
    ),
    const Text(
      'AI-generated suggestions may be inaccurate. A clinician can assess your symptoms.',
    ),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SelectableText(result),
      ),
    ),
    FilledButton(
      onPressed: () => pushScreen(context, const DoctorSearchScreen()),
      child: const Text('Find a doctor'),
    ),
    OutlinedButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Edit symptoms'),
    ),
  ]);
}
