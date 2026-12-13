import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/visit_assistant/screens/guidance_screen.dart';
import 'package:medico/features/visit_assistant/screens/image_assessment_screen.dart';
import 'package:medico/features/visit_assistant/screens/skin_photo_screen.dart';

class VisitAssistantScreen extends StatefulWidget {
  const VisitAssistantScreen({super.key});

  @override
  State<VisitAssistantScreen> createState() => _VisitAssistantScreenState();
}

class _VisitAssistantScreenState extends State<VisitAssistantScreen> {
  String notes = '';
  Uint8List? image;
  bool consent = false;

  @override
  Widget build(BuildContext context) => ScreenLayout('Symptom checker', [
    Image.asset(
      'assets/images/medical-kit-3d.png',
      height: 120,
      excludeFromSemantics: true,
    ),
    const Text(
      'Organize symptoms and questions for your clinician. AI output can be inaccurate. This tool cannot diagnose conditions or assess emergencies.',
    ),
    buildTextField(
      'What changed and when?',
      (s) {
        notes = s;
        if (consent) {
          setState(() {
            consent = false;
          });
        }
      },
      lines: 5,
      limit: 2000,
    ),
    if (image != null) ...[
      Image.memory(image!, height: 160),
      TextButton(
        onPressed: () => setState(() {
          image = null;
          consent = false;
        }),
        child: const Text('Remove photo'),
      ),
    ],
    OutlinedButton.icon(
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text('Check a skin photo'),
      onPressed: () async {
        final file = await Navigator.push<Uint8List>(
          context,
          MaterialPageRoute(builder: (_) => const SkinPhotoScreen()),
        );
        if (file != null && mounted) {
          setState(() {
            image = file;
            consent = false;
          });
        }
      },
    ),
    const Text(
      'Exclude identifying information, faces and private documents. The text and optional photo will be sent to OpenAI through Medico for analysis.',
    ),
    CheckboxListTile(
      value: consent,
      title: const Text('I agree to send this information for AI processing.'),
      onChanged: (v) => setState(() => consent = v == true),
    ),
    AsyncButton('Prepare questions', () async {
      if (notes.trim().isEmpty || !consent) {
        throw StateError('Add a description and confirm consent.');
      }
      final input = notes, photo = image;
      final user = account;
      await user.reload();
      if (!account.emailVerified) {
        throw StateError('Verify your email from Profile first.');
      }
      await user.getIdToken(true);
      if (!mounted ||
          !consent ||
          input != notes ||
          photo != image ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      try {
        final reply = await FirebaseFunctions.instanceFor(region: 'us-central1')
            .httpsCallable(
              'prepareVisit',
              options: HttpsCallableOptions(
                timeout: const Duration(seconds: 60),
              ),
            )
            .call({
              'notes': input,
              'consent': true,
              if (photo != null) 'image': base64Encode(photo),
            });
        if (mounted && consent && input == notes && photo == image) {
          if (!context.mounted ||
              FirebaseAuth.instance.currentUser?.uid != user.uid) {
            return;
          }
          final result = reply.data['text'] as String;
          pushScreen(
            context,
            photo == null
                ? GuidanceScreen(result)
                : ImageAssessmentScreen(result, photo),
          );
        }
      } on FirebaseFunctionsException catch (e) {
        throw StateError(
          e.code == 'resource-exhausted'
              ? 'Daily request limit reached.'
              : 'AI service unavailable. You can still book a visit.',
        );
      }
    }),
  ]);
}
