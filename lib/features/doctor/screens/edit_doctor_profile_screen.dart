import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class EditDoctorProfileScreen extends StatefulWidget {
  const EditDoctorProfileScreen(this.id, this.data, {super.key});
  final String id;
  final DocumentData data;

  @override
  State<EditDoctorProfileScreen> createState() =>
      _EditDoctorProfileScreenState();
}

class _EditDoctorProfileScreenState extends State<EditDoctorProfileScreen> {
  late String about = widget.data['about'] ?? '',
      fee = (widget.data['consultationFee'] ?? 0).toString(),
      years = (widget.data['experienceYears'] ?? 0).toString();

  @override
  Widget build(BuildContext context) => ScreenLayout('Professional details', [
    const Text('Your verified name and specialty are managed by the clinic.'),
    buildTextField(
      'About your practice',
      (s) => about = s,
      initial: about,
      lines: 5,
      limit: 2000,
    ),
    buildTextField(
      'Consultation fee in PKR',
      (s) => fee = s,
      initial: fee,
      number: true,
      limit: 7,
    ),
    buildTextField(
      'Years of experience',
      (s) => years = s,
      initial: years,
      number: true,
      limit: 2,
    ),
    AsyncButton('Save public profile', () async {
      final amount = int.tryParse(fee), experience = int.tryParse(years);
      if (amount == null ||
          amount < 0 ||
          amount > 1000000 ||
          experience == null ||
          experience < 0 ||
          experience > 90) {
        throw StateError('Check the fee and experience.');
      }
      await db.collection('doctors').doc(widget.id).update({
        'about': about,
        'consultationFee': amount,
        'currency': 'PKR',
        'experienceYears': experience,
      });
      if (context.mounted) Navigator.pop(context);
    }),
  ]);
}
