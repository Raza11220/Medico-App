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
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/features/doctor_directory/utils/doctor_fields.dart';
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
    return ScreenLayout('Appointment details', [
      FirestoreDocument(ref, (a) {
        if (a.isEmpty) return const Text('Visit unavailable.');
        final status = a['status'];
        final start = (a['startAt'] as Timestamp).toDate();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppointmentHeader(appointment: a),
            if (!doctor)
              FirestoreDocument(
                db.collection('doctors').doc(a['doctorId']),
                (d) => Column(
                  children: [
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: DoctorAvatar(
                          demo: d['isDemo'] == true,
                          photo: DoctorPhoto.details,
                        ),
                        title: Text(d['name'] ?? 'Doctor'),
                        subtitle: Text(d['specialty'] ?? ''),
                      ),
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
                            specialty: doctorText(d, 'specialty', ''),
                            fee: doctorFee(d),
                          ),
                        ),
                        child: const Text('Reschedule visit'),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (a['fee'] != null)
              Text(
                "Consultation fee  \u2022  ${a['currency'] ?? 'PKR'} ${a['fee']}",
              ),
            if (status == 'confirmed') ...[
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xffe1f4f8),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: const Row(
                  children: [
                    MedicoIcon(MedicoGlyph.video),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Video consultation opens 10 minutes before your appointment.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    pushScreen(context, VideoLobbyScreen(appointmentId: id)),
                child: const Text('Join video call'),
              ),
            ],
            if (status == 'confirmed' || status == 'completed') ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => pushScreen(
                  context,
                  AppointmentChatScreen(
                    appointmentId: id,
                    title: 'Consultation',
                  ),
                ),
                child: Text(
                  status == 'completed'
                      ? 'View messages'
                      : doctor
                      ? 'Message patient'
                      : 'Message doctor',
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: SelectableText(
                'Reference $id',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
            if (doctor && ['confirmed', 'completed'].contains(status))
              ActionTile(
                'Patient medical history',
                'Your previous visits with this patient',
                Icons.folder_outlined,
                () => pushScreen(
                  context,
                  PatientHistoryScreen(visitId: id, visit: a),
                ),
              ),
            if (status == 'confirmed' && doctor)
              ActionTile(
                'Finish consultation',
                start.isAfter(DateTime.now())
                    ? "Draft now. Issue from ${formatVisitTime(context, a['startAt'])}"
                    : 'Write summary and prescription',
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

class AppointmentHeader extends StatelessWidget {
  const AppointmentHeader({required this.appointment, super.key});
  final DocumentData appointment;

  @override
  Widget build(BuildContext context) {
    final status = appointment['status'];
    final confirmed = status == 'confirmed';
    final label = switch (status) {
      'confirmed' => 'Appointment confirmed',
      'requested' => 'Awaiting confirmation',
      'completed' => 'Consultation complete',
      'cancelled' => 'Appointment cancelled',
      'rejected' => 'Request declined',
      _ => 'Appointment details',
    };
    return Column(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: const Color(0xffddf6f6),
          child: confirmed || status == 'completed'
              ? const MedicoIcon(MedicoGlyph.check, size: 34)
              : status == 'requested'
              ? const MedicoIcon(MedicoGlyph.clock, size: 32)
              : const Icon(Icons.event_busy_outlined),
        ),
        const SizedBox(height: 16),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        const SizedBox(height: 8),
        Text(
          formatVisitTime(context, appointment['startAt']),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (appointment['patientName'] is String)
          Text(
            "Patient: ${appointment['patientName']}",
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}
