import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
  });

  final String doctorId;
  final String doctorName;
  final bool isDemo;

  @override
  State<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _slotsStream;

  String? _selectedSlotId;
  String? _bookingId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  CollectionReference<Map<String, dynamic>> get _slots =>
      FirebaseFirestore.instance
          .collection('doctors')
          .doc(widget.doctorId)
          .collection('slots');

  void _loadSlots() {
    _selectedSlotId = null;
    _slotsStream = _slots
        .where('startAt', isGreaterThan: Timestamp.now())
        .orderBy('startAt')
        .limit(60)
        .snapshots();
  }

  String _slotLabel(Timestamp start, Timestamp end) {
    final localStart = start.toDate().toLocal();
    final localEnd = end.toDate().toLocal();
    final material = MaterialLocalizations.of(context);

    final date = material.formatMediumDate(localStart);
    final startTime = TimeOfDay.fromDateTime(localStart).format(context);
    final endTime = TimeOfDay.fromDateTime(localEnd).format(context);

    final sameDay = localStart.year == localEnd.year &&
        localStart.month == localEnd.month &&
        localStart.day == localEnd.day;

    final endLabel = sameDay
        ? endTime
        : '${material.formatMediumDate(localEnd)}, $endTime';

    return '$date\n$startTime – $endLabel';
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _book() async {
    if (_saving || _selectedSlotId == null || _bookingId != null) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('Please sign in again.');
      return;
    }

    final firestore = FirebaseFirestore.instance;
    final slotId = _selectedSlotId!;
    final slotRef = _slots.doc(slotId);
    final profileRef = firestore.collection('users').doc(user.uid);
    final appointmentRef = firestore.collection('appointments').doc();

    setState(() => _saving = true);

    try {
      await firestore.runTransaction<void>((transaction) async {
        // Read the profile and slot before making any writes.
        final profileSnapshot = await transaction.get(profileRef);
        final slotSnapshot = await transaction.get(slotRef);

        final rawName = profileSnapshot.data()?['name'];

        if (rawName is! String ||
            rawName.trim().isEmpty ||
            rawName.length > 100) {
          throw StateError(
            'Your profile name is missing. Sign out and sign in again '
                'to complete your profile, then retry.',
          );
        }

        final slot = slotSnapshot.data();

        if (slot == null || slot['status'] != 'available') {
          throw StateError('This slot is no longer available.');
        }

        final start = slot['startAt'];
        final end = slot['endAt'];

        if (start is! Timestamp || end is! Timestamp) {
          throw StateError('This slot has invalid timing.');
        }

        if (!start.toDate().isAfter(DateTime.now())) {
          throw StateError('This slot has already started.');
        }

        if (!end.toDate().isAfter(start.toDate())) {
          throw StateError('This slot has invalid timing.');
        }

        transaction.set(appointmentRef, {
          'patientId': user.uid,
          'patientName': rawName,
          'doctorId': widget.doctorId,
          'slotId': slotId,
          'startAt': start,
          'endAt': end,
          'status': 'requested',
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(slotRef, {
          'status': 'reserved',
          'appointmentId': appointmentRef.id,
        });
      });

      if (!mounted) return;

      setState(() => _bookingId = appointmentRef.id);
    } on StateError catch (error) {
      _message(error.message.toString());

      if (mounted) {
        setState(() => _selectedSlotId = null);
      }
    } on FirebaseException catch (error) {
      _message(
        error.code == 'permission-denied'
            ? 'Booking access was denied. Check that the latest rules '
            'are published and your profile name is saved.'
            : 'Could not reserve the slot (${error.code}). '
            'Check your connection and try again.',
      );
    } catch (_) {
      _message('Booking could not be completed. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _slotList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _slotsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _saving ? null : () => setState(_loadSlots),
              child: const Text('Could not load slots. Tap to retry.'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final slots = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          final start = data['startAt'];
          final end = data['endAt'];

          return data['status'] == 'available' &&
              start is Timestamp &&
              end is Timestamp &&
              start.toDate().isAfter(DateTime.now()) &&
              end.toDate().isAfter(start.toDate());
        }).toList();

        if (slots.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No available slots. Please check later.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: slots.length,
          separatorBuilder: (context, index) =>
          const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final slot = slots[index];
            final data = slot.data();
            final selected = slot.id == _selectedSlotId;

            return Card(
              elevation: 0,
              color: selected
                  ? const Color(0xFFE1F5F4)
                  : AppColors.white,
              child: ListTile(
                selected: selected,
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(
                  Icons.schedule,
                  color: AppColors.teal,
                ),
                title: Text(
                  _slotLabel(
                    data['startAt'] as Timestamp,
                    data['endAt'] as Timestamp,
                  ),
                  style: const TextStyle(height: 1.6),
                ),
                trailing: Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: AppColors.teal,
                ),
                onTap: _saving
                    ? null
                    : () => setState(() => _selectedSlotId = slot.id),
              ),
            );
          },
        );
      },
    );
  }

  Widget _bookingForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.doctorName,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Choose an available slot.\n'
                    'Times are shown in your device timezone.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your profile name will be shared with this doctor '
                    'with your booking request.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                  fontSize: 13,
                ),
              ),
              if (widget.isDemo) ...[
                const SizedBox(height: 12),
                const Text(
                  'Demo doctor: this is a test booking.',
                  style: TextStyle(color: AppColors.teal),
                ),
              ],
            ],
          ),
        ),
        Expanded(child: _slotList()),
        Padding(
          padding: const EdgeInsets.all(24),
          child: ElevatedButton(
            onPressed:
            _saving || _selectedSlotId == null ? null : _book,
            child: _saving
                ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text('Request appointment'),
          ),
        ),
      ],
    );
  }

  Widget _success() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 72,
            color: AppColors.teal,
          ),
          const SizedBox(height: 24),
          const Text(
            'Request received',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.isDemo
                ? 'Your demo booking has been saved. '
                'No real consultation is scheduled.'
                : 'Your slot is reserved while you wait '
                'for the doctor to accept your request.',
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.6),
          ),
          const SizedBox(height: 20),
          SelectableText(
            'Reference: $_bookingId',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to doctor'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Book appointment'),
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: _bookingId != null ? _success() : _bookingForm(),
            ),
          ),
        ),
      ),
    );
  }
}