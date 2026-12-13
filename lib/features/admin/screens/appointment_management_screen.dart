import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/appointments/services/appointment_service.dart';

class AppointmentManagementScreen extends StatelessWidget {
  const AppointmentManagementScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenLayout('Appointment register', [
    FirestoreList(db.collection('appointments'), 'No visits.', (d) {
      final a = d.data();
      return ActionTile(
        "${a['patientName']} · ${a['status']}",
        "${formatVisitTime(context, a['startAt'])}\nDoctor ${a['doctorId']}",
        Icons.event_note,
        ['requested', 'confirmed'].contains(a['status']) &&
                a['startAt'] is Timestamp &&
                (a['startAt'] as Timestamp).toDate().isAfter(DateTime.now())
            ? () async {
                if (!await confirmAction(
                  context,
                  'Cancel appointment?',
                  'The patient and doctor will lose this reservation.',
                )) {
                  return;
                }
                try {
                  await cancelVisit(d.reference, a);
                } catch (_) {
                  if (context.mounted) {
                    showMessage(
                      context,
                      'The appointment could not be cancelled.',
                    );
                  }
                }
              }
            : null,
      );
    }, sort: 'startAt'),
  ]);
}
