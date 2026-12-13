import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';
import 'package:medico/features/records/screens/record_details_screen.dart';
import 'package:medico/features/records/screens/record_editor_screen.dart';

class MedicalRecordsScreen extends StatelessWidget {
  const MedicalRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Health records', style: Theme.of(context).textTheme.headlineSmall),
      ActionTile(
        'Add personal record',
        'Save a note or photograph a report',
        Icons.add_a_photo_outlined,
        () => pushScreen(context, const RecordEditorScreen()),
      ),
      FirestoreList(
        personal.collection('records'),
        'No personal records yet.',
        (d) => ActionTile(
          d.data()['title'],
          formatVisitTime(context, d.data()['createdAt']),
          Icons.folder_outlined,
          () => pushScreen(context, RecordDetailsScreen(d)),
        ),
      ),
      const SizedBox(height: 24),
      Text(
        'Consultation summaries',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      FirestoreList(
        db
            .collection('prescriptions')
            .where('patientId', isEqualTo: account.uid),
        'No consultations on file.',
        (d) => ActionTile(
          formatVisitTime(context, d.data()['createdAt']),
          'Summary and prescription',
          Icons.medication_outlined,
          () => pushScreen(context, ConsultationSummaryScreen(d.data())),
        ),
      ),
    ],
  );
}
