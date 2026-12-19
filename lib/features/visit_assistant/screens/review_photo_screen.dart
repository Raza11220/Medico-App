import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/visit_assistant/screens/image_assessment_screen.dart';
import 'package:medico/features/visit_assistant/services/visit_photo.dart';
import 'package:medico/features/visit_assistant/services/visit_request.dart';

class ReviewPhotoScreen extends StatefulWidget {
  const ReviewPhotoScreen(
    this.image, {
    super.key,
    this.notes = '',
    this.pick = pickVisitPhoto,
  });
  final Uint8List image;
  final String notes;
  final Future<Uint8List?> Function(ImageSource) pick;

  @override
  State<ReviewPhotoScreen> createState() => _ReviewPhotoScreenState();
}

class _ReviewPhotoScreenState extends State<ReviewPhotoScreen> {
  late Uint8List image = widget.image;
  late String notes = widget.notes;
  bool consent = false, busy = false;

  Future<void> _replace(ImageSource source) async {
    if (busy) return;
    setState(() {
      busy = true;
      consent = false;
    });
    try {
      final replacement = await widget.pick(source);
      if (mounted && replacement != null) image = replacement;
    } on StateError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Unable to open the photo. Check permissions and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _analyze() async {
    if (busy) return;
    if (notes.trim().isEmpty || !consent) {
      throw StateError('Describe your concern and confirm consent.');
    }
    setState(() => busy = true);
    try {
      final result = await requestVisitGuidance(
        notes.trim(),
        photo: image,
        stillConsented: () => mounted && consent,
      );
      if (!mounted || result == null) return;
      setState(() => consent = false);
      final retry = await pushScreen<bool>(
        context,
        ImageAssessmentScreen(
          result.questions,
          image,
          observation: result.observation,
        ),
      );
      if (mounted && retry == true) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Review your photo', [
    Text(
      'Ready for review?',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text(
      'Check the focus and remove identifying details before sending.',
    ),
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: const Color(0xffe5eef6),
        child: Image.memory(image, height: 204, fit: BoxFit.contain),
      ),
    ),
    Wrap(
      alignment: WrapAlignment.spaceBetween,
      children: [
        if (!isWindowsDesktop)
          TextButton(
            onPressed: busy ? null : () => _replace(ImageSource.camera),
            child: const Text('Retake photo'),
          ),
        TextButton(
          onPressed: busy ? null : () => _replace(ImageSource.gallery),
          child: const Text('Choose another'),
        ),
      ],
    ),
    const Text(
      'What have you noticed?',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    TextFormField(
      initialValue: notes,
      enabled: !busy,
      minLines: 1,
      maxLines: 5,
      maxLength: 2000,
      decoration: InputDecoration(
        hintText: 'Itching, redness or another concern',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onChanged: (value) => setState(() {
        notes = value;
        consent = false;
      }),
    ),
    Card.outlined(
      color: Colors.white,
      child: CheckboxListTile(
        value: consent,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          useLocalAssistant
              ? 'I agree to send this test photo and notes to Ollama on my computer.'
              : 'I agree to send this photo and notes to OpenAI through Medico for AI processing.',
        ),
        onChanged: busy ? null : (v) => setState(() => consent = v == true),
      ),
    ),
    if (useLocalAssistant)
      const Text(
        'Use fictional notes and a non-identifying test image only. Processing may take up to four minutes.',
      ),
    AbsorbPointer(
      absorbing: busy,
      child: AsyncButton('Analyze photo', _analyze),
    ),
    const Text(
      'AI guidance is not a medical diagnosis.',
      textAlign: TextAlign.center,
    ),
  ], keepFieldsMounted: true);
}
