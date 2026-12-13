import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class EditPatientProfileScreen extends StatefulWidget {
  const EditPatientProfileScreen(this.profile, {super.key});
  final DocumentData profile;

  @override
  State<EditPatientProfileScreen> createState() =>
      _EditPatientProfileScreenState();
}

class _EditPatientProfileScreenState extends State<EditPatientProfileScreen> {
  late final DocumentData values = {
    'name': account.displayName ?? '',
    'dob': '',
    'gender': '',
    'allergies': '',
    'specialty': '',
    'registration': '',
    'qualifications': '',
    'role': 'Patient',
    ...widget.profile,
  };

  @override
  Widget build(BuildContext context) => ScreenLayout('Edit profile', [
    buildTextField(
      'Full name',
      (v) => values['name'] = v,
      initial: values['name'],
    ),
    OutlinedButton.icon(
      icon: const MedicoIcon(MedicoGlyph.calendarMuted),
      label: Text(values['dob'] == '' ? 'Choose date of birth' : values['dob']),
      onPressed: () async {
        final d = await showDatePicker(
          context: context,
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          initialDate: DateTime.tryParse(values['dob']) ?? DateTime(2000),
        );
        if (d != null && mounted) {
          setState(() => values['dob'] = d.toIso8601String().split('T').first);
        }
      },
    ),
    DropdownButtonFormField<String>(
      initialValue: values['gender'] == '' ? null : values['gender'],
      hint: const Text('Gender'),
      items: [
        for (final g in ['Male', 'Female', 'Other'])
          DropdownMenuItem(value: g, child: Text(g)),
      ],
      onChanged: (g) => values['gender'] = g,
    ),
    buildTextField(
      'Allergies (optional)',
      (v) => values['allergies'] = v,
      initial: values['allergies'],
      lines: 4,
      limit: 10000,
    ),
    AsyncButton('Save changes', () async {
      if (values['name'] == '' || values['gender'] == '') {
        throw StateError('Enter your name and gender.');
      }
      final u = account;
      final batch = db.batch();
      batch.set(db.collection('profiles').doc(u.uid), {
        ...values,
        'email': u.email,
        'createdAt': values['createdAt'] ?? serverTimestamp,
        'updatedAt': serverTimestamp,
      });
      batch.set(personal, {
        'name': values['name'],
        'updatedAt': serverTimestamp,
      }, SetOptions(merge: true));
      await batch.commit();
      await u.updateDisplayName(values['name']);
      if (context.mounted) Navigator.pop(context);
    }),
  ]);
}
