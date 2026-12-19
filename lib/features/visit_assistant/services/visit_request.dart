import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:medico/core/platform_support.dart';
import 'package:medico/features/visit_assistant/services/local_symptom_assistant.dart';

bool get useLocalAssistant =>
    kDebugMode &&
    (isWindowsDesktop || const bool.fromEnvironment('MEDICO_LOCAL_AI'));

typedef VisitResult = ({String questions, String? observation});

Future<VisitResult?> requestVisitGuidance(
  String input, {
  Uint8List? photo,
  required bool Function() stillConsented,
}) async {
  if (input.trim().isEmpty || input.length > 2000) {
    throw StateError('Enter a description of up to 2,000 characters.');
  }
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null) throw StateError('Sign in to continue.');
  bool valid() => stillConsented() && auth.currentUser?.uid == user.uid;
  if (!valid()) return null;
  await user.reload();
  if (!valid()) return null;
  if (auth.currentUser?.emailVerified != true) {
    throw StateError('Verify your email from Profile first.');
  }
  await user.getIdToken(true);
  if (!valid()) return null;
  try {
    final VisitResult result;
    if (useLocalAssistant) {
      result = await const LocalSymptomAssistant().analyze(
        input,
        consent: true,
        photo: photo,
      );
    } else {
      final reply = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(
            'prepareVisit',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
          )
          .call({
            'notes': input,
            'consent': true,
            if (photo != null) 'image': base64Encode(photo),
          });
      result = (questions: reply.data['text'] as String, observation: null);
    }
    return valid() ? result : null;
  } on FirebaseFunctionsException catch (e) {
    throw StateError(
      e.code == 'resource-exhausted'
          ? 'Daily request limit reached.'
          : 'AI service unavailable. You can still book a visit.',
    );
  }
}
