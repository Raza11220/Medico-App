import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/appointments/screens/booking_complete_screen.dart';
import 'package:medico/features/appointments/screens/booking_summary_screen.dart';
import 'package:medico/features/appointments/services/appointment_service.dart';

class ChooseTimeScreen extends StatefulWidget {
  const ChooseTimeScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
    required this.day,
    this.replaceId,
  });

  final String doctorId;
  final String doctorName;
  final bool isDemo;
  final DateTime day;
  final String? replaceId;

  @override
  State<ChooseTimeScreen> createState() => _ChooseTimeScreenState();
}

class _ChooseTimeScreenState extends State<ChooseTimeScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _slotsStream;

  String? _selectedSlotId;
  String? _bookingId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  CollectionReference<Map<String, dynamic>> get _slots => FirebaseFirestore
      .instance
      .collection('doctors')
      .doc(widget.doctorId)
      .collection('slots');

  void _loadSlots() {
    _selectedSlotId = null;
    _slotsStream = _slots
        .where(
          'startAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(widget.day),
        )
        .where(
          'startAt',
          isLessThan: Timestamp.fromDate(
            DateTime(widget.day.year, widget.day.month, widget.day.day + 1),
          ),
        )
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

    final sameDay =
        localStart.year == localEnd.year &&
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

    setState(() => _saving = true);

    try {
      final doctorRef = firestore.collection('doctors').doc(widget.doctorId);
      final doctor = (await doctorRef.get()).data();
      final selected = (await slotRef.get()).data();
      if (doctor == null ||
          selected == null ||
          selected['status'] != 'available') {
        throw StateError('Time unavailable.');
      }
      if (!mounted) return;
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BookingSummaryScreen(
            widget.doctorName,
            selected,
            doctor['consultationFee'] ?? 0,
            doctor['currency'] ?? 'PKR',
            reschedule: widget.replaceId != null,
          ),
        ),
      );
      if (ok != true || !mounted) return;
      final bookingId = await reserveVisit(
        doctorId: widget.doctorId,
        patientId: user.uid,
        slotId: slotId,
        doctor: doctor,
        selected: selected,
        replaceId: widget.replaceId,
      );
      if (!mounted) return;

      setState(() => _bookingId = bookingId);
    } on StateError catch (error) {
      _message(error.message.toString());

      if (mounted) {
        setState(() => _selectedSlotId = null);
      }
    } on FirebaseException catch (error) {
      _message(
        error.code == 'permission-denied'
            ? 'This booking could not be saved. '
                  'Check your profile and select an available time.'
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
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final slot = slots[index];
            final data = slot.data();
            final selected = slot.id == _selectedSlotId;

            return Card(
              elevation: 0,
              color: selected ? const Color(0xFFE1F5F4) : AppColors.white,
              child: ListTile(
                selected: selected,
                contentPadding: const EdgeInsets.all(16),
                leading: const MedicoIcon(MedicoGlyph.clock),
                title: Text(
                  _slotLabel(
                    data['startAt'] as Timestamp,
                    data['endAt'] as Timestamp,
                  ),
                  style: const TextStyle(height: 1.6),
                ),
                trailing: selected
                    ? const MedicoIcon(MedicoGlyph.check)
                    : const Icon(Icons.circle_outlined, color: AppColors.teal),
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
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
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
            onPressed: _saving || _selectedSlotId == null ? null : _book,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Review booking'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Choose a time'),
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: _bookingId != null
                  ? BookingCompleteScreen(_bookingId!, widget.isDemo)
                  : _bookingForm(),
            ),
          ),
        ),
      ),
    );
  }
}
