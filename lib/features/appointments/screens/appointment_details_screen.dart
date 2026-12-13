import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/appointments/screens/choose_date_screen.dart';
import 'package:medico/features/appointments/services/appointment_service.dart';
import 'package:medico/features/chat/screens/appointment_chat_screen.dart';
import 'package:medico/features/doctor/screens/complete_visit_screen.dart';
import 'package:medico/features/doctor/screens/patient_history_screen.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';
import 'package:medico/features/video_call/screens/video_lobby_screen.dart';

class AppointmentDetailsScreen extends StatelessWidget {
  const AppointmentDetailsScreen(this.id, {super.key, this.doctor = false});
  final String id;
  final bool doctor;

  @override
  Widget build(BuildContext context) {
    final ref = db.collection('appointments').doc(id);
    return ScreenLayout('Visit details', [
      FirestoreDocument(ref, (a) {
        if (a.isEmpty) return const Text('Visit unavailable.');
        final status = a['status'];
        final start = (a['startAt'] as Timestamp).toDate();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ActionTile(
              formatVisitTime(context, a['startAt']),
              "${a['patientName']} · $status",
              Icons.event_available,
              null,
            ),
            if (!doctor)
              FirestoreDocument(
                db.collection('doctors').doc(a['doctorId']),
                (d) => Column(
                  children: [
                    ListTile(
                      leading: DoctorAvatar(
                        demo: d['isDemo'] == true,
                        photo: DoctorPhoto.details,
                      ),
                      title: Text(d['name'] ?? 'Doctor'),
                      subtitle: Text(d['specialty'] ?? ''),
                    ),
                    if (d['isPublished'] == true &&
                        ['requested', 'confirmed'].contains(status) &&
                        start.isAfter(DateTime.now()))
                      OutlinedButton(
                        onPressed: () => pushScreen(
                          context,
                          ChooseDateScreen(
                            doctorId: a['doctorId'],
                            doctorName: d['name'],
                            isDemo: d['isDemo'] == true,
                            replaceId: id,
                          ),
                        ),
                        child: const Text('Reschedule visit'),
                      ),
                  ],
                ),
              ),
            if (a['fee'] != null)
              Text("Consultation fee · ${a['currency']} ${a['fee']}"),
            SelectableText('Reference $id'),
            if (status == 'confirmed' || status == 'completed')
              ActionTile(
                'Messages',
                'Private consultation chat',
                Icons.chat_outlined,
                () => pushScreen(
                  context,
                  AppointmentChatScreen(
                    appointmentId: id,
                    title: 'Consultation',
                  ),
                ),
              ),
            if (status == 'confirmed')
              ActionTile(
                'Video consultation',
                'Check your call details',
                Icons.videocam_outlined,
                () => pushScreen(context, VideoLobbyScreen(appointmentId: id)),
              ),
            if (doctor && ['confirmed', 'completed'].contains(status))
              ActionTile(
                'Patient medical history',
                'Your previous visits with this patient',
                Icons.folder_outlined,
                () => pushScreen(
                  context,
                  PatientHistoryScreen(
                    doctorId: a['doctorId'],
                    patientId: a['patientId'],
                  ),
                ),
              ),
            if (status == 'confirmed' && doctor)
              ActionTile(
                'Finish consultation',
                'Write summary and prescription',
                Icons.edit_note,
                () => pushScreen(context, CompleteVisitScreen(id, a)),
              ),
            if (status == 'completed')
              FirestoreList(
                db
                    .collection('prescriptions')
                    .where(
                      doctor ? 'doctorId' : 'patientId',
                      isEqualTo: a[doctor ? 'doctorId' : 'patientId'],
                    )
                    .where(FieldPath.documentId, isEqualTo: id),
                'No summary was issued.',
                (d) => ActionTile(
                  'Visit summary',
                  'Read or save PDF',
                  Icons.description_outlined,
                  () =>
                      pushScreen(context, ConsultationSummaryScreen(d.data())),
                ),
              ),
            if (['requested', 'confirmed'].contains(status) &&
                start.isAfter(DateTime.now()))
              AsyncButton('Cancel appointment', () async {
                if (!await confirmAction(
                  context,
                  'Cancel this appointment?',
                  'The time will become available to other patients.',
                )) {
                  return;
                }
                await cancelVisit(ref, a);
              }),
          ],
        );
      }),
    ]);
  }
}
