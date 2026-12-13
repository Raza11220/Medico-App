import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/features/appointments/screens/appointment_details_screen.dart';

class UpcomingVisit extends StatelessWidget {
  const UpcomingVisit({super.key, required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<DocumentData>>(
        stream: db
            .collection('appointments')
            .where('patientId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('Visit details are unavailable.');
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final now = Timestamp.now();
          final visits =
              snapshot.data!.docs.where((doc) {
                final d = doc.data(), start = d['startAt'];
                return d['doctorId'] is String &&
                    ['requested', 'confirmed'].contains(d['status']) &&
                    start is Timestamp &&
                    start.compareTo(now) > 0;
              }).toList()..sort(
                (a, b) => (a['startAt'] as Timestamp).compareTo(b['startAt']),
              );
          if (visits.isEmpty) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('No upcoming appointments.'),
              ),
            );
          }
          final visit = visits.first;
          return Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FirestoreDocument(
                    db.collection('doctors').doc(visit['doctorId']),
                    (d) => Row(
                      children: [
                        DoctorAvatar(
                          demo: d['isDemo'] == true,
                          photo: DoctorPhoto.upcoming,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d['name'] ?? 'Doctor',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(formatVisitTime(context, visit['startAt'])),
                              Text(visit['status']),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        pushScreen(context, AppointmentDetailsScreen(visit.id)),
                    child: const Text('View appointment'),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
