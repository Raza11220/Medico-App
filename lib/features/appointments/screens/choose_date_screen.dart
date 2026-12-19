import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/appointments/screens/booking_complete_screen.dart';
import 'package:medico/features/appointments/screens/booking_summary_screen.dart';
import 'package:medico/features/appointments/screens/choose_time_screen.dart';
import 'package:medico/features/appointments/services/appointment_service.dart';

class ChooseDateScreen extends StatefulWidget {
  const ChooseDateScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
    this.replaceId,
    this.specialty = '',
    this.fee = '',
    this.availability,
  });
  final String doctorId, doctorName, specialty, fee;
  final bool isDemo;
  final String? replaceId;
  final Stream<List<VisitSlot>>? availability;

  @override
  State<ChooseDateScreen> createState() => _ChooseDateScreenState();
}

class _ChooseDateScreenState extends State<ChooseDateScreen> {
  DateTime? _day;
  VisitSlot? _selected;
  String? _bookingId;
  bool _saving = false;

  CollectionReference<Map<String, dynamic>> get _slots => FirebaseFirestore
      .instance
      .collection('doctors')
      .doc(widget.doctorId)
      .collection('slots');
  late Stream<List<VisitSlot>> _availability = _loadSlots();

  Stream<List<VisitSlot>> _loadSlots() =>
      widget.availability ??
      _slots
          .where('startAt', isGreaterThan: Timestamp.now())
          .orderBy('startAt')
          .snapshots()
          .map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                if (doc.data() case {
                  'status': 'available',
                  'startAt': final Timestamp start,
                  'endAt': final Timestamp end,
                })
                  (id: doc.id, start: start, end: end),
            ],
          );
  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _book() async {
    if (_saving || _selected == null || _bookingId != null) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('Please sign in again.');
      return;
    }

    final firestore = FirebaseFirestore.instance;
    final slotId = _selected!.id;
    final slotRef = _slots.doc(slotId);

    setState(() => _saving = true);

    try {
      final doctorRef = firestore.collection('doctors').doc(widget.doctorId);
      final doctor = (await doctorRef.get()).data();
      final selected = (await slotRef.get()).data();
      if (doctor == null ||
          selected == null ||
          selected['status'] != 'available' ||
          selected['startAt'] != _selected?.start ||
          selected['endAt'] != _selected?.end) {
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
        setState(() => _selected = null);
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

  Widget _slotPicker(
    BuildContext context,
    AsyncSnapshot<List<VisitSlot>> snapshot,
  ) {
    if (snapshot.hasError) {
      return Center(
        child: TextButton(
          onPressed: _saving
              ? null
              : () => setState(() {
                  _availability = _loadSlots();
                  _selected = null;
                }),
          child: const Text('Could not load slots. Tap to retry.'),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final now = Timestamp.now();
    final days = <DateTime, List<VisitSlot>>{};
    for (final slot in snapshot.data!) {
      if (slot.start.compareTo(now) <= 0 ||
          slot.end.compareTo(slot.start) <= 0) {
        continue;
      }
      final day = DateUtils.dateOnly(slot.start.toDate().toLocal());
      (days[day] ??= []).add(slot);
    }
    final day = days.containsKey(_day) ? _day : days.keys.firstOrNull;
    final times = days[day] ?? const <VisitSlot>[];
    final chosen = times.contains(_selected) ? _selected : null;
    final locale = MaterialLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              DoctorAvatar(demo: widget.isDemo, photo: DoctorPhoto.booking),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.doctorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    if (widget.specialty.isNotEmpty) Text(widget.specialty),
                    if (widget.isDemo)
                      const Text('Demo doctor. Test booking only.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (day == null)
          const Text('No available dates yet.')
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text(
                'Select a date',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(locale.formatMonthYear(day)),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final date in days.keys)
                  ChoiceChip(
                    key: ValueKey(date),
                    showCheckmark: false,
                    tooltip: locale.formatFullDate(date),
                    label: Text(
                      locale.formatShortDate(date),
                      textAlign: TextAlign.center,
                    ),
                    labelStyle: TextStyle(
                      color: date == day ? Colors.white : AppColors.navy,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: Theme.of(context).colorScheme.primary,
                    backgroundColor: Colors.white,
                    selected: day == date,
                    onSelected: _saving
                        ? null
                        : (_) {
                            if (day == date) return;
                            setState(() {
                              _day = date;
                              _selected = null;
                            });
                          },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ChooseTimeScreen(
            slots: times,
            selected: chosen,
            onSelected: _saving
                ? null
                : (slot) => setState(() {
                    _day = day;
                    _selected = slot;
                  }),
          ),
          if (_selected != null && chosen == null)
            const Text(
              'This slot is no longer available. Choose another time.',
            ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const MedicoIcon(MedicoGlyph.video),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    chosen == null
                        ? 'Video consultation'
                        : 'Video consultation  \u2022  ${chosen.end.toDate().difference(chosen.start.toDate()).inMinutes} min',
                  ),
                ),
              ],
            ),
          ),
          if (widget.fee.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  const Expanded(child: Text('Consultation fee')),
                  Flexible(
                    child: Text(
                      widget.fee,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'Your name will be shared with the doctor when you request the appointment.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving || chosen == null ? null : _book,
            child: Text(_saving ? 'Please wait…' : 'Review booking'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          _bookingId != null
              ? 'Booking request'
              : widget.replaceId == null
              ? 'Book appointment'
              : 'Reschedule visit',
        ),
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _bookingId != null
                ? BookingCompleteScreen(_bookingId!, widget.isDemo)
                : StreamBuilder<List<VisitSlot>>(
                    stream: _availability,
                    builder: _slotPicker,
                  ),
          ),
        ),
      ),
    ),
  );
}
