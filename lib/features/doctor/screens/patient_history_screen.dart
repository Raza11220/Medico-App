import 'package:medico/features/doctor/screens/complete_visit_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';

class PatientHistoryScreen extends StatelessWidget {
  const PatientHistoryScreen({
    super.key,
    required this.visitId,
    required this.visit,
  });
  final String visitId;
  final DocumentData visit;
  @override
  Widget build(BuildContext context) => ScreenLayout(
    'Patient medical history',
    [
      Card(
        child: ListTile(
          title: Text(visit['patientName'] ?? 'Patient'),
          subtitle: Text(formatVisitTime(context, visit['startAt'])),
        ),
      ),
      const Card(
        color: Color(0xfffff1e7),
        child: ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Confirm allergies with the patient'),
          subtitle: Text('Private profile details are not shared here.'),
        ),
      ),
      Text(
        'Previous consultations with you',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      FirestoreList(
        db
            .collection('prescriptions')
            .where('doctorId', isEqualTo: visit['doctorId'])
            .where('patientId', isEqualTo: visit['patientId']),
        'No previous consultations with you.',
        (doc) => ActionTile(
          formatVisitTime(context, doc['createdAt']),
          'Notes and prescription',
          Icons.description_outlined,
          () => pushScreen(context, ConsultationSummaryScreen(doc.data())),
        ),
      ),
      const Text(
        'Only records from your consultations with this patient are shown.',
      ),
    ],
    footer: visit['status'] == 'confirmed'
        ? FilledButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CompleteVisitScreen(visitId, visit),
              ),
            ),
            child: const Text('Write prescription'),
          )
        : null,
  );
}
