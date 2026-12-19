import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    this.fromSettings = false,
    this.sendLink,
  });
  final bool fromSettings;
  final Future<void> Function(String email)? sendLink;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  String email = '';
  bool sent = false;

  Future<void> _send() async {
    final address = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      throw StateError('Enter a valid email.');
    }
    try {
      if (widget.sendLink != null) {
        await widget.sendLink!(address);
      } else {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: address);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') rethrow;
    }
    if (mounted && address == email.trim()) setState(() => sent = true);
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Reset password', [
    Text(
      'Forgot your password?',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text('We will email you a secure reset link.'),
    Center(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xffdef5f5),
          borderRadius: BorderRadius.circular(28),
        ),
        child: const Icon(
          Icons.alternate_email,
          size: 44,
          color: AppColors.teal,
        ),
      ),
    ),
    const Text('Email address', style: TextStyle(fontWeight: FontWeight.w600)),
    TextField(
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      maxLength: 254,
      decoration: InputDecoration(
        hintText: 'you@example.com',
        counterText: '',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onChanged: (value) {
        email = value;
        if (sent) setState(() => sent = false);
      },
    ),
    AsyncButton(sent ? 'Resend reset link' : 'Send reset link', _send),
    Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xffe5f2ff),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Check your inbox',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              sent
                  ? 'If an account exists for this email, a reset link is on its way. Check your spam folder too.'
                  : 'Use the link to choose a new password. Check your spam folder if needed.',
            ),
          ],
        ),
      ),
    ),
    TextButton(
      onPressed: () => Navigator.maybePop(context),
      child: Text(widget.fromSettings ? 'Back to settings' : 'Back to sign in'),
    ),
  ], keepFieldsMounted: true);
}
