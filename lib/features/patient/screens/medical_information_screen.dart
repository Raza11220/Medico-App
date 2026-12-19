import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class MedicalInformationScreen extends StatefulWidget {
  const MedicalInformationScreen(this.history, {super.key});
  final String history;
  @override
  State<MedicalInformationScreen> createState() =>
      _MedicalInformationScreenState();
}

class _MedicalInformationScreenState extends State<MedicalInformationScreen> {
  late String history = widget.history;
  late final owner = account.uid;
  @override
  Widget build(BuildContext context) {
    final profile = db.collection('profiles').doc(owner);
    return ScreenLayout('Medical information', [
      Text(
        'Allergies and medical history',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const Text('These details are saved in your private profile.'),
      TextFormField(
        initialValue: history,
        minLines: 5,
        maxLines: 10,
        maxLength: 10000,
        onChanged: (value) => history = value,
        decoration: const InputDecoration(
          hintText: 'Add any relevant details',
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      AsyncButton('Save changes', () async {
        await profile.update({
          'allergies': history.trim(),
          'updatedAt': serverTimestamp,
        });
        if (context.mounted) Navigator.pop(context);
      }),
    ], keepFieldsMounted: true);
  }
}
