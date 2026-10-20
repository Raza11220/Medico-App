import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../chat/appointment_chat_screen.dart';

import 'doctor_availability_screen.dart';
import '../video_call/video_call_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
  });

  final String doctorId;
  final String doctorName;
  final bool isDemo;

  @override
  State<DoctorDashboardScreen> createState() =>
      _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _appointmentsStream;

  String? _busyId;
  bool _signingOut = false;
  bool _pendingOnly = true;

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

    return value is String && value.trim().isNotEmpty
        ? value.trim()
        : fallback;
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

  Future<void> _signOut() async {
    if (_signingOut || _busyId != null) return;

    setState(() => _signingOut = true);

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      _message('Could not sign out. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Future<void> _decide(
      String appointmentId,
      String patientLabel,
      bool accept,
      ) async {
    if (_busyId != null || _signingOut) return;

    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            accept ? 'Accept appointment?' : 'Reject appointment?',
          ),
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
              child: Text(accept ? 'Accept' : 'Reject'),
            ),
          ],
        );
      },
    );

    if (approved != true ||
        !mounted ||
        _busyId != null ||
        _signingOut) {
      return;
    }

    setState(() => _busyId = appointmentId);

    try {
      final firestore = FirebaseFirestore.instance;
      final appointmentRef =
      firestore.collection('appointments').doc(appointmentId);

      await firestore.runTransaction<void>((transaction) async {
        final appointmentSnapshot = await transaction.get(appointmentRef);
        final booking = appointmentSnapshot.data();

        if (booking == null) {
          throw StateError('This appointment no longer exists.');
        }

        if (booking['doctorId'] != widget.doctorId) {
          throw StateError('This appointment belongs to another doctor.');
        }

        if (booking['status'] != 'requested') {
          throw StateError('This request has already been processed.');
        }

        final start = _date(booking['startAt']);

        if (accept && (start == null || !start.isAfter(DateTime.now()))) {
          throw StateError(
            'This appointment time has passed. '
                'Use a new future booking to test acceptance.',
          );
        }

        final slotId = booking['slotId'];

        if (slotId is! String ||
            slotId.isEmpty ||
            slotId.contains('/')) {
          throw StateError('The appointment has an invalid slot.');
        }

        final slotRef = firestore
            .collection('doctors')
            .doc(widget.doctorId)
            .collection('slots')
            .doc(slotId);

        final slotSnapshot = await transaction.get(slotRef);
        final slot = slotSnapshot.data();

        if (slot == null ||
            slot['status'] != 'reserved' ||
            slot['appointmentId'] != appointmentId) {
          throw StateError(
            'The reserved slot does not match this appointment.',
          );
        }

        transaction.update(appointmentRef, {
          'status': accept ? 'confirmed' : 'rejected',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (!accept) {
          transaction.update(slotRef, {
            'status': 'available',
            'appointmentId': FieldValue.delete(),
          });
        }
      });

      _message(
        accept
            ? 'Appointment confirmed.'
            : 'Request declined. Slot released.',
      );
    } on StateError catch (error) {
      _message(error.message.toString());
    } on FirebaseException catch (error) {
      _message(
        error.code == 'permission-denied'
            ? 'Access denied. Check the published rules, '
            'doctor userId, and appointment time.'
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
    final actionsEnabled = _busyId == null && !_signingOut;

    final material = MaterialLocalizations.of(context);
    final dateLabel = start == null
        ? 'Date unavailable'
        : material.formatFullDate(start);

    String timeLabel = 'Time unavailable';

    if (start != null) {
      timeLabel = TimeOfDay.fromDateTime(start).format(context);

      if (end != null) {
        final endTime = TimeOfDay.fromDateTime(end).format(context);
        final sameDay = start.year == end.year &&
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
                child: Icon(
                  Icons.person_outline,
                  color: AppColors.teal,
                ),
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
                      requested
                          ? 'Consultation request'
                          : 'Consultation',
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
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            _statusLabel(status),
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            dateLabel,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(timeLabel),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const Text(
            'Patient ID',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            patientId,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          const Text(
            'Booking reference',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            document.id,
            style: const TextStyle(fontSize: 12),
          ),
          if (status == 'confirmed' || status == 'completed') ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: !actionsEnabled ? null : () {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AppointmentChatScreen(
                    appointmentId: document.id,
                    title: patientName.isEmpty ? 'Chat with patient' : patientName,
                  ),
                ));
              },
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(status == 'completed' ? 'View chat' : 'Chat with patient'),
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
                    builder: (_) => VideoCallScreen(
                      appointmentId: document.id,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.video_call_outlined),
              label: const Text('Join video call'),
            ),
          ],
          if (requested) ...[
            if (!future) ...[
              const SizedBox(height: 12),
              const Text(
                'This appointment time has passed. '
                    'Acceptance is unavailable.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (busy)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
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
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _appointmentList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointmentsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _info(
            'Could not load appointments. Check your '
                'connection and Firebase Rules.',
            retry: true,
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data!.docs.where((doc) {
          return !_pendingOnly || doc.data()['status'] == 'requested';
        }).toList();

        documents.sort((a, b) {
          final aDate = _date(a.data()['startAt']);
          final bDate = _date(b.data()['startAt']);

          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;

          return _pendingOnly
              ? aDate.compareTo(bDate)
              : bDate.compareTo(aDate);
        });

        if (documents.isEmpty) {
          return _info(
            _pendingOnly
                ? 'No pending appointment requests.'
                : 'No appointments yet.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: documents.length,
          separatorBuilder: (context, index) =>
          const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return _appointmentCard(documents[index]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Doctor dashboard'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'My availability',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: _signingOut || _busyId != null
                ? null
                : () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DoctorAvailabilityScreen(
                    doctorId: widget.doctorId,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signingOut || _busyId != null ? null : _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctorName,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Manage your consultation requests.\n'
                            'Times use your device timezone.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      if (widget.isDemo) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Demo account · No real consultations',
                          style: TextStyle(color: AppColors.teal),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        children: [
                          ChoiceChip(
                            label: const Text('Pending'),
                            selected: _pendingOnly,
                            onSelected: (_) {
                              setState(() => _pendingOnly = true);
                            },
                          ),
                          ChoiceChip(
                            label: const Text('All appointments'),
                            selected: !_pendingOnly,
                            onSelected: (_) {
                              setState(() => _pendingOnly = false);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: _appointmentList()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
