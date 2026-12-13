import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/appointments/screens/appointment_details_screen.dart';
import 'package:medico/features/chat/screens/appointment_chat_screen.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';
import 'package:medico/features/video_call/screens/video_lobby_screen.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key, required this.user});

  final User user;

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _appointmentsStream;

  final Map<String, Future<DocumentSnapshot<Map<String, dynamic>>>>
  _doctorRequests = {};

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  @override
  void didUpdateWidget(covariant MyAppointmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user.uid != widget.user.uid) {
      _doctorRequests.clear();
      _loadAppointments();
    }
  }

  void _loadAppointments() {
    _appointmentsStream = FirebaseFirestore.instance
        .collection('appointments')
        .where('patientId', isEqualTo: widget.user.uid)
        .snapshots();
  }

  void _retryAppointments() {
    setState(() {
      _doctorRequests.clear();
      _loadAppointments();
    });
  }

  String _readText(
    Map<String, dynamic> data,
    String field, [
    String fallback = '',
  ]) {
    final value = data[field];
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  DateTime? _readDate(Map<String, dynamic> data, String field) {
    final value = data[field];
    return value is Timestamp ? value.toDate().toLocal() : null;
  }

  void _findDoctor() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const DoctorSearchScreen()));
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.teal),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('My appointments'),
        const SizedBox(height: 8),
        const Text(
          'Your booking requests and consultation history.\n'
          'Times are shown in your device timezone.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 24),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          key: ValueKey(widget.user.uid),
          stream: _appointmentsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              final denied =
                  error is FirebaseException &&
                  error.code == 'permission-denied';

              return Column(
                children: [
                  _emptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load appointments',
                    message: denied
                        ? 'Your visits are unavailable. '
                              'Try signing in again.'
                        : 'Check your internet connection and try again.',
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _retryAppointments,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              );
            }

            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final appointments = snapshot.data!.docs.toList();

            // Sort locally to avoid needing a composite Firestore index.
            // Latest appointment date appears first.
            appointments.sort((a, b) {
              final aDate = _readDate(a.data(), 'startAt');
              final bDate = _readDate(b.data(), 'startAt');

              if (aDate == null && bDate == null) return 0;
              if (aDate == null) return 1;
              if (bDate == null) return -1;

              return bDate.compareTo(aDate);
            });

            if (appointments.isEmpty) {
              return Column(
                children: [
                  _emptyState(
                    icon: Icons.calendar_month_outlined,
                    title: 'No appointments yet',
                    message:
                        'Find a doctor and choose an available '
                        'slot to make your first booking.',
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _findDoctor,
                    child: const Text('Find a doctor'),
                  ),
                ],
              );
            }

            // The parent already scrolls, so this list must not scroll.
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: appointments.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final appointment = appointments[index];
                return _appointmentCard(appointment.id, appointment.data());
              },
            );
          },
        ),
      ],
    );
  }

  Widget _doctorHeading(String doctorId) {
    if (doctorId.isEmpty || doctorId.contains('/')) {
      return const Text('Doctor details unavailable');
    }

    final request = _doctorRequests.putIfAbsent(
      doctorId,
      () =>
          FirebaseFirestore.instance.collection('doctors').doc(doctorId).get(),
    );

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: request,
      builder: (context, snapshot) {
        final doctor = snapshot.data?.data();

        if (snapshot.hasError ||
            (snapshot.connectionState == ConnectionState.done &&
                doctor == null)) {
          return const Text(
            'Doctor details unavailable',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          );
        }

        if (doctor == null) {
          return const Text(
            'Loading doctor…',
            style: TextStyle(color: AppColors.textSecondary),
          );
        }

        return Row(
          children: [
            DoctorAvatar(
              demo: doctor['isDemo'] == true,
              photo: DoctorPhoto.visits,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _readText(doctor, 'name', 'Doctor'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _readText(doctor, 'specialty', 'Specialty not provided'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  if (doctor['isDemo'] == true) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Demo booking · No real consultation',
                      style: TextStyle(fontSize: 12, color: AppColors.teal),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    String label;
    Color color;
    Color background;

    switch (status) {
      case 'requested':
        label = 'Awaiting approval';
        color = const Color(0xFF8A5800);
        background = const Color(0xFFFFF3D6);
        break;
      case 'accepted':
      case 'confirmed':
        label = 'Confirmed';
        color = const Color(0xFF087C65);
        background = const Color(0xFFE0F5ED);
        break;
      case 'completed':
        label = 'Completed';
        color = AppColors.navy;
        background = const Color(0xFFE8EEFA);
        break;
      case 'cancelled':
      case 'canceled':
        label = 'Cancelled';
        color = AppColors.textSecondary;
        background = const Color(0xFFF0F2F5);
        break;
      case 'rejected':
        label = 'Declined';
        color = const Color(0xFFB3261E);
        background = const Color(0xFFFCE9E7);
        break;
      default:
        label = 'Status unavailable';
        color = AppColors.textSecondary;
        background = const Color(0xFFF0F2F5);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.navy, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(String id, Map<String, dynamic> data) {
    final start = _readDate(data, 'startAt');
    final end = _readDate(data, 'endAt');
    final status = _readText(data, 'status');
    final doctorId = _readText(data, 'doctorId');
    final localizations = MaterialLocalizations.of(context);

    final dateLabel = start == null
        ? 'Date unavailable'
        : localizations.formatFullDate(start);

    String timeLabel = 'Time unavailable';

    if (start != null) {
      timeLabel = TimeOfDay.fromDateTime(start).format(context);

      if (end != null) {
        final endTime = TimeOfDay.fromDateTime(end).format(context);
        final sameDay =
            start.year == end.year &&
            start.month == end.month &&
            start.day == end.day;

        timeLabel += sameDay
            ? ' – $endTime'
            : ' – ${localizations.formatMediumDate(end)}, $endTime';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AppointmentDetailsScreen(id)),
            ),
            icon: const MedicoIcon(MedicoGlyph.file),
            label: const Text('Visit details'),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(child: _doctorHeading(doctorId))],
          ),
          const SizedBox(height: 16),
          _statusBadge(status),
          const SizedBox(height: 6),
          _detailRow(Icons.calendar_today_outlined, dateLabel),
          _detailRow(Icons.access_time, timeLabel),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),
          const Text(
            'Booking reference',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          SelectableText(
            id,
            style: const TextStyle(fontSize: 12, color: AppColors.navy),
          ),
          if (status == 'confirmed' || status == 'completed') ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AppointmentChatScreen(
                      appointmentId: id,
                      title: 'Chat with doctor',
                    ),
                  ),
                );
              },
              icon: const MedicoIcon(MedicoGlyph.chat, color: AppColors.teal),
              label: Text(
                status == 'completed' ? 'View chat' : 'Chat with doctor',
              ),
            ),
          ],
          if (status == 'confirmed') ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VideoLobbyScreen(appointmentId: id),
                  ),
                );
              },
              icon: const MedicoIcon(MedicoGlyph.videoWhite),
              label: const Text('Join video call'),
            ),
          ],
          if (status == 'requested') ...[
            const SizedBox(height: 12),
            const Text(
              'Request saved. Doctor approval is pending.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
