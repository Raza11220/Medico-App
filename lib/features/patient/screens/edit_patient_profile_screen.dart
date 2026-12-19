import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/profile_photo.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class EditPatientProfileScreen extends StatefulWidget {
  const EditPatientProfileScreen(
    this.profile, {
    super.key,
    this.photo = const ProfilePhoto(),
  });
  final DocumentData profile;
  final Widget photo;

  @override
  State<EditPatientProfileScreen> createState() =>
      _EditPatientProfileScreenState();
}

class _EditPatientProfileScreenState extends State<EditPatientProfileScreen> {
  late final DocumentData values = {
    'name': widget.profile['name'] ?? account.displayName ?? '',
    'dob': '',
    'gender': '',
    'allergies': '',
    'specialty': '',
    'registration': '',
    'qualifications': '',
    'role': 'Patient',
    ...widget.profile,
  };

  InputDecoration _field(String hint, [MedicoGlyph? icon]) => InputDecoration(
    hintText: hint,
    prefixIcon: icon == null ? null : MedicoIcon(icon, size: 20),
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );

  Widget _label(String text) =>
      Text(text, style: const TextStyle(fontWeight: FontWeight.w700));

  @override
  Widget build(BuildContext context) {
    final dob = DateTime.tryParse(values['dob'] ?? '');
    final validDate =
        dob != null && dob.year >= 1900 && !dob.isAfter(DateTime.now());
    return ScreenLayout('Your profile', [
      Text(
        'Tell us about yourself',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const Text(
        'A few details help personalise your care.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
      widget.photo,
      _label('Full name'),
      TextFormField(
        initialValue: values['name'],
        maxLength: 100,
        textCapitalization: TextCapitalization.words,
        decoration: _field('Your full name', MedicoGlyph.personMuted),
        onChanged: (v) => values['name'] = v.trim(),
      ),
      _label('Date of birth'),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.navy,
          minimumSize: const Size(0, 52),
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const MedicoIcon(MedicoGlyph.calendarMuted, size: 20),
        label: Text(
          validDate
              ? MaterialLocalizations.of(context).formatFullDate(dob)
              : 'Choose date of birth',
        ),
        onPressed: () async {
          final d = await showDatePicker(
            context: context,
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
            initialDate: validDate ? dob : DateTime(2000),
          );
          if (d != null && mounted) {
            setState(
              () => values['dob'] = d.toIso8601String().split('T').first,
            );
          }
        },
      ),
      _label('Gender'),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final g in ['Male', 'Female', 'Other'])
            ChoiceChip(
              label: Text(g),
              selected: values['gender'] == g,
              backgroundColor: Colors.white,
              selectedColor: const Color(0xffddf6f6),
              showCheckmark: false,
              side: BorderSide(
                color: values['gender'] == g
                    ? AppColors.teal
                    : AppColors.border,
              ),
              onSelected: (_) => setState(() => values['gender'] = g),
            ),
        ],
      ),
      _label('Allergies / medical history (optional)'),
      TextFormField(
        initialValue: values['allergies'],
        maxLines: 3,
        maxLength: 10000,
        decoration: _field('Add any relevant details'),
        onChanged: (v) => values['allergies'] = v.trim(),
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
    ], keepFieldsMounted: true);
  }
}
