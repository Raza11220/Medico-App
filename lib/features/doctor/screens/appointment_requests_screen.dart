import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/section_filters.dart';
import 'package:medico/features/appointments/screens/appointment_details_screen.dart';
import 'package:medico/features/appointments/services/appointment_service.dart';
import 'package:medico/features/chat/screens/appointment_chat_screen.dart';
import 'package:medico/features/video_call/screens/video_lobby_screen.dart';

class AppointmentRequestsScreen extends StatefulWidget {
  const AppointmentRequestsScreen({super.key, required this.doctorId});

  final String doctorId;

  @override
  State<AppointmentRequestsScreen> createState() =>
      _AppointmentRequestsScreenState();
}

class _AppointmentRequestsScreenState extends State<AppointmentRequestsScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _appointmentsStream;

  String? _busyId;

  String filter = 'requested';
  bool get _pendingOnly => filter == 'requested';

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  void _loadAppointments() {
    _appointmentsStream = FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: widget.doctorId)
        .snapshots();
  }

  DateTime? _date(dynamic value) {
    return value is Timestamp ? value.toDate().toLocal() : null;
  }

  String _text(
    Map<String, dynamic> data,
    String field, [
    String fallback = '',
  ]) {
    final value = data[field];

    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'requested':
        return 'Awaiting approval';
      case 'confirmed':
      case 'accepted':
        return 'Confirmed';
      case 'rejected':
        return 'Declined';
      case 'completed':
        return 'Completed';
      case 'cancelled':
      case 'canceled':
        return 'Cancelled';
      default:
        return 'Status unavailable';
    }
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _decide(
    String appointmentId,
    String patientLabel,
    bool accept,
  ) async {
    if (_busyId != null) return;

    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(accept ? 'Accept appointment?' : 'Decline appointment?'),
          content: Text(
            accept
                ? 'Confirm this appointment for $patientLabel?'
                : 'Decline this request for $patientLabel '
                      'and release its slot?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Go back'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(accept ? 'Accept' : 'Decline'),
            ),
          ],
        );
      },
    );

    if (approved != true || !mounted || _busyId != null) {
      return;
    }

    setState(() => _busyId = appointmentId);

    try {
      await decideVisit(
        doctorId: widget.doctorId,
        appointmentId: appointmentId,
        accept: accept,
      );
      _message(
        accept ? 'Appointment confirmed.' : 'Request declined. Slot released.',
      );
    } on StateError catch (error) {
      _message(error.message.toString());
    } on FirebaseException catch (error) {
      _message(
        error.code == 'permission-denied'
            ? 'Unable to update this visit. '
                  'Check its status and try again.'
            : 'Could not save (${error.code}). '
                  'Check your connection and retry.',
      );
    } catch (_) {
      _message('Could not update the appointment. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Widget _info(String message, {bool retry = false}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 44,
              color: AppColors.teal,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            if (retry) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => setState(_loadAppointments),
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _appointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final start = _date(data['startAt']);
    final end = _date(data['endAt']);
    final status = _text(data, 'status');
    final patientName = _text(data, 'patientName');
    final patientId = _text(data, 'patientId', 'Unavailable');

    final requested = status == 'requested';
    final future = start != null && start.isAfter(DateTime.now());
    final busy = _busyId == document.id;
    final actionsEnabled = _busyId == null;

    final material = MaterialLocalizations.of(context);
    final dateLabel = start == null
        ? 'Date unavailable'
        : material.formatFullDate(start);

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
            : ' – ${material.formatMediumDate(end)}, $endTime';
      }
    }

    final statusColor = status == 'rejected'
        ? const Color(0xFFB3261E)
        : requested
        ? const Color(0xFF8A5800)
        : AppColors.teal;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE1F5F4),
                child: Icon(Icons.person_outline, color: AppColors.teal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patientName.isEmpty
                          ? 'Patient name unavailable'
                          : patientName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      requested ? 'Consultation request' : 'Consultation',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (patientName.isEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'This older booking has no saved patient name.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            _statusLabel(status),
            style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Text(dateLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(timeLabel),
          const SizedBox(height: 16),
          if (status == 'confirmed' || status == 'completed') ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: !actionsEnabled
                  ? null
                  : () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AppointmentChatScreen(
                            appointmentId: document.id,
                            title: patientName.isEmpty
                                ? 'Chat with patient'
                                : patientName,
                          ),
                        ),
                      );
                    },
              icon: const MedicoIcon(MedicoGlyph.chat, color: AppColors.teal),
              label: Text(
                status == 'completed' ? 'View chat' : 'Chat with patient',
              ),
            ),
          ],
          if (status == 'confirmed') ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: !actionsEnabled
                  ? null
                  : () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              VideoLobbyScreen(appointmentId: document.id),
                        ),
                      );
                    },
              icon: const MedicoIcon(MedicoGlyph.videoWhite),
              label: const Text('Join video call'),
            ),
          ],
          if (requested) ...[
            if (!future) ...[
              const SizedBox(height: 12),
              const Text(
                'This appointment time has passed. '
                'Acceptance is unavailable.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
            const SizedBox(height: 20),
            if (busy)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: actionsEnabled && future
                          ? () => _decide(
                              document.id,
                              patientName.isEmpty
                                  ? 'this patient'
                                  : patientName,
                              true,
                            )
                          : null,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: actionsEnabled
                          ? () => _decide(
                              document.id,
                              patientName.isEmpty
                                  ? 'this patient'
                                  : patientName,
                              false,
                            )
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: const Color(0xFFB3261E),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                ],
              ),
          ],
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    AppointmentDetailsScreen(document.id, doctor: true),
              ),
            ),
            icon: const MedicoIcon(MedicoGlyph.file),
            label: const Text('Visit details'),
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Booking reference'),
            children: [
              SelectableText('Patient ID  $patientId'),
              SelectableText(document.id),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointmentsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _info(
            'Could not load appointments. Check your '
            'connection and try again.',
            retry: true,
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final all = snapshot.data!.docs;
        final count = all
            .where((doc) => doc.data()['status'] == 'requested')
            .length;
        final documents = all.where((doc) {
          final status = doc.data()['status'];
          return filter == 'all' ||
              status == filter ||
              (filter == 'confirmed' && status == 'accepted');
        }).toList();

        documents.sort((a, b) {
          final aDate = _date(a.data()['startAt']);
          final bDate = _date(b.data()['startAt']);

          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;

          return _pendingOnly ? aDate.compareTo(bDate) : bDate.compareTo(aDate);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: documents.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Your booking requests',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const Text('Review visits in your local time zone.'),
                  const SizedBox(height: 12),
                  SectionFilters(
                    options: {
                      'requested': 'Pending ($count)',
                      'confirmed': 'Confirmed',
                      'rejected': 'Declined',
                      'all': 'All',
                    },
                    selected: filter,
                    onChanged: (value) => setState(() => filter = value),
                  ),
                  if (documents.isEmpty)
                    _info('No appointments in this category.'),
                ],
              );
            }
            final doc = documents[index - 1];
            return Padding(
              key: ValueKey(doc.id),
              padding: const EdgeInsets.only(top: 12),
              child: _appointmentCard(doc),
            );
          },
        );
      },
    );
  }
}
