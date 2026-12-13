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
    required this.doctorId,
    required this.patientId,
  });
  final String doctorId, patientId;
  @override
  Widget build(BuildContext context) =>
      ScreenLayout('Patient medical history', [
        const Text('Previous consultations with you'),
        FirestoreList(
          db
              .collection('prescriptions')
              .where('doctorId', isEqualTo: doctorId)
              .where('patientId', isEqualTo: patientId),
          'No previous consultations with you.',
          (doc) => ActionTile(
            formatVisitTime(context, doc['createdAt']),
            'Notes and prescription',
            Icons.description_outlined,
            () => pushScreen(context, ConsultationSummaryScreen(doc.data())),
          ),
        ),
      ]);
}
