import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class VisitAssistantScreen extends StatefulWidget {
  const VisitAssistantScreen({super.key});

  @override
  State<VisitAssistantScreen> createState() => _VisitAssistantScreenState();
}

class _VisitAssistantScreenState extends State<VisitAssistantScreen> {
  String notes = '', result = '';
  Uint8List? image;
  bool consent = false;

  @override
  Widget build(BuildContext context) => ScreenLayout('Prepare for a visit', [
    const Text(
      'Organize symptoms and questions for your clinician. AI output can be inaccurate. This tool cannot diagnose conditions or assess emergencies.',
    ),
    buildTextField(
      'What changed and when?',
      (s) {
        notes = s;
        if (consent || result.isNotEmpty) {
          setState(() {
            consent = false;
            result = '';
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
          result = '';
        }),
        child: const Text('Remove photo'),
      ),
    ],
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
          if (mounted) {
            setState(() {
              image = data;
              consent = false;
              result = '';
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
      if (notes.isEmpty || !consent) {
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
          setState(() => result = reply.data['text']);
        }
      } on FirebaseFunctionsException catch (e) {
        throw StateError(
          e.code == 'resource-exhausted'
              ? 'Daily request limit reached.'
              : 'AI service unavailable. You can still book a visit.',
        );
      }
    }),
    if (result.isNotEmpty) SelectableText(result),
  ]);
}
