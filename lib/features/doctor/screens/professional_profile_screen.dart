import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/doctor/screens/edit_doctor_profile_screen.dart';

class ProfessionalProfileScreen extends StatelessWidget {
  const ProfessionalProfileScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => ScreenLayout('My public profile', [
    FirestoreDocument(
      db.collection('doctors').doc(id),
      (d) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionTile(
            d['name'] ?? 'Doctor',
            "${d['specialty']} · ${d['qualification'] ?? ''}",
            Icons.verified_outlined,
            null,
          ),
          Text(d['about'] ?? ''),
          Text(
            "${d['currency'] ?? 'PKR'} ${d['consultationFee'] ?? 0} per visit",
          ),
          FilledButton(
            onPressed: () =>
                pushScreen(context, EditDoctorProfileScreen(id, d)),
            child: const Text('Edit professional details'),
          ),
        ],
      ),
    ),
  ]);
}
