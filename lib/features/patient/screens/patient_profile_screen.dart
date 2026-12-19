import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/features/patient/screens/medical_information_screen.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/doctor/screens/doctor_application_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/patient/screens/edit_patient_profile_screen.dart';
import 'package:medico/features/support/screens/help_screen.dart';

class PatientProfileScreen extends StatelessWidget {
  const PatientProfileScreen({super.key, required this.openRecords});
  final VoidCallback openRecords;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Profile & settings',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      FirestoreDocument(db.collection('profiles').doc(account.uid), (d) {
        final name = d['name'] ?? account.displayName ?? 'My profile';
        void edit() => pushScreen(context, EditPatientProfileScreen(d));
        return Column(
          children: [
            StreamBuilder(
              stream: personal
                  .collection('privateImages')
                  .doc('avatar')
                  .snapshots()
                  .map((doc) => privatePhotoBytes(doc.data())),
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                return PatientIdentity(
                  name: name,
                  email: account.email ?? '',
                  photo: bytes == null ? null : MemoryImage(bytes),
                  onTap: edit,
                );
              },
            ),
            const SizedBox(height: 12),
            ActionTile(
              'Personal information',
              'Name, photo and date of birth',
              Icons.person_outline,
              edit,
            ),
            ActionTile(
              'Medical information',
              'Allergies and medical history',
              Icons.medical_services_outlined,
              () => pushScreen(
                context,
                MedicalInformationScreen(d['allergies'] ?? ''),
              ),
            ),
          ],
        );
      }),
      ActionTile(
        'Health records',
        'Reports and prescriptions',
        Icons.folder_outlined,
        openRecords,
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
        () =>
            pushScreen(context, const ResetPasswordScreen(fromSettings: true)),
      ),
      AsyncButton('Sign out', signOut),
    ],
  );
}

class PatientIdentity extends StatelessWidget {
  const PatientIdentity({
    super.key,
    required this.name,
    required this.email,
    required this.onTap,
    this.photo,
  });
  final String name, email;
  final ImageProvider? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    return Card.outlined(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: const Color(0xffdef6f6),
          backgroundImage: photo,
          child: photo == null ? Text(initials) : null,
        ),
        title: Text(name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(email),
        onTap: onTap,
      ),
    );
  }
}
