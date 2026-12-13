import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  String email = '';

  @override
  Widget build(BuildContext context) => ScreenLayout('Reset password', [
    const Text('Enter the email address you use for Medico.'),
    buildTextField('Email address', (v) => email = v, limit: 254),
    AsyncButton('Send reset link', () async {
      if (!email.contains('@')) throw StateError('Enter a valid email.');
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'user-not-found') rethrow;
      }
      if (context.mounted) {
        showMessage(context, 'If the account exists, check your inbox.');
        Navigator.pop(context);
      }
    }),
  ]);
}
