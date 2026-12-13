import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class DoctorApplicationScreen extends StatefulWidget {
  const DoctorApplicationScreen({super.key});

  @override
  State<DoctorApplicationScreen> createState() =>
      _DoctorApplicationScreenState();
}

class _DoctorApplicationScreenState extends State<DoctorApplicationScreen> {
  String name = account.displayName ?? '',
      specialty = '',
      qualification = '',
      registration = '';

  @override
  Widget build(BuildContext context) {
    final ref = db.collection('doctorApplications').doc(account.uid);
    return ScreenLayout('Doctor verification', [
      FirestoreDocument(
        ref,
        (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Application status · ${d['status'] ?? 'Not submitted'}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (d['status'] != 'approved' && d['status'] != 'pending') ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Your registration number is visible only to you and reviewers. Your name, specialty and qualifications appear in search after approval.',
                ),
              ),
              buildTextField(
                'Professional name',
                (v) => name = v,
                initial: name,
              ),
              buildTextField('Specialty', (v) => specialty = v),
              buildTextField(
                'Qualification',
                (v) => qualification = v,
                limit: 500,
              ),
              buildTextField(
                'Registration number',
                (v) => registration = v,
                limit: 200,
              ),
              AsyncButton('Submit for verification', () async {
                if ([
                  name,
                  specialty,
                  qualification,
                  registration,
                ].any((v) => v.isEmpty)) {
                  throw StateError('Complete every field.');
                }
                await ref.set({
                  'name': name,
                  'registration': registration,
                  'specialty': specialty,
                  'qualification': qualification,
                  'status': 'pending',
                  'updatedAt': serverTimestamp,
                });
                if (context.mounted) {
                  showMessage(context, 'Application submitted.');
                }
              }),
            ] else
              const Text(
                'Your dashboard updates automatically after approval.',
              ),
          ],
        ),
      ),
    ]);
  }
}
