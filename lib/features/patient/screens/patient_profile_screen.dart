import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/profile_photo.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/doctor/screens/doctor_application_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/patient/screens/edit_patient_profile_screen.dart';
import 'package:medico/features/support/screens/help_screen.dart';

class PatientProfileScreen extends StatelessWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ProfilePhoto(),
      FirestoreDocument(
        db.collection('profiles').doc(account.uid),
        (d) => ActionTile(
          d['name'] ?? account.displayName ?? 'My profile',
          account.email ?? '',
          Icons.manage_accounts_outlined,
          () => pushScreen(context, EditPatientProfileScreen(d)),
        ),
      ),
      if (!account.emailVerified)
        AsyncButton('Send verification email', () async {
          await account.sendEmailVerification();
          if (context.mounted) {
            showMessage(context, 'Check your email for the verification link.');
          }
        }),
      ActionTile(
        'Doctor registration',
        'Apply or check approval status',
        Icons.badge_outlined,
        () => pushScreen(context, const DoctorApplicationScreen()),
      ),
      ActionTile(
        'Notifications',
        'Updates and push preferences',
        Icons.notifications_outlined,
        () => pushScreen(context, const NotificationsScreen()),
      ),
      ActionTile(
        'Help & complaints',
        'Contact Medico support',
        Icons.help_outline,
        () => pushScreen(context, const HelpScreen()),
      ),
      ActionTile(
        'Reset password',
        'Receive an email link',
        Icons.lock_outline,
        () => pushScreen(context, const ResetPasswordScreen()),
      ),
      AsyncButton('Sign out', signOut),
    ],
  );
}
