import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/features/doctor/widgets/weekly_availability.dart';
import 'package:medico/core/widgets/medico_icon.dart';

class DoctorAvailabilityScreen extends StatefulWidget {
  const DoctorAvailabilityScreen({super.key, required this.doctorId});

  final String doctorId;

  @override
  State<DoctorAvailabilityScreen> createState() =>
      _DoctorAvailabilityScreenState();
}

DateTime nextSlotStart(DateTime now) {
  const interval = Duration.microsecondsPerMinute * 30;
  final next = (now.microsecondsSinceEpoch ~/ interval + 1) * interval;
  return DateTime.fromMicrosecondsSinceEpoch(next, isUtc: now.isUtc);
}

class _DoctorAvailabilityScreenState extends State<DoctorAvailabilityScreen> {
  late DateTime _day;
  late TimeOfDay _time;
  bool _saving = false;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream;

  CollectionReference<Map<String, dynamic>> get _slots => FirebaseFirestore
      .instance
      .collection('doctors')
      .doc(widget.doctorId)
      .collection('slots');

  @override
  void initState() {
    super.initState();
    final start = nextSlotStart(DateTime.now());
    _day = DateUtils.dateOnly(start);
    _time = TimeOfDay.fromDateTime(start);
    _loadSlots();
  }

  void _loadSlots() {
    _stream = _slots
        .where('endAt', isGreaterThan: Timestamp.now())
        .orderBy('endAt')
        .snapshots();
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDay = today.add(const Duration(days: 365));
    final initial = _day.isBefore(today)
        ? today
        : _day.isAfter(lastDay)
        ? lastDay
        : _day;

    final result = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: lastDay,
    );

    if (result != null && mounted) {
      setState(() => _day = result);
    }
  }

  Future<void> _pickTime() async {
    final result = await showTimePicker(context: context, initialTime: _time);

    if (result == null || !mounted) return;

    if (result.minute != 0 && result.minute != 30) {
      _message('Choose a time ending in :00 or :30, such as 10:30 AM.');
      return;
    }

    setState(() => _time = result);
  }

  Future<void> _addSlot() async {
    if (_saving) return;

    final start = DateTime(
      _day.year,
      _day.month,
      _day.day,
      _time.hour,
      _time.minute,
    );
    final end = start.add(const Duration(minutes: 30));

    if (!start.isAfter(DateTime.now())) {
      _message('Choose a future date and time.');
      return;
    }

    setState(() => _saving = true);

    try {
      // Check existing slots, including older manually created slots.
      final existing = await _slots
          .where('endAt', isGreaterThan: Timestamp.fromDate(start))
          .get(const GetOptions(source: Source.server));

      for (final document in existing.docs) {
        final data = document.data();
        final existingStart = data['startAt'];
        final existingEnd = data['endAt'];

        if (existingStart is Timestamp &&
            existingEnd is Timestamp &&
            existingStart.toDate().isBefore(end) &&
            existingEnd.toDate().isAfter(start)) {
          throw StateError(
            'A slot already overlaps this time. Choose another time.',
          );
        }
      }

      // A stable ID prevents this app from adding the same start twice.
      final reference = _slots.doc(
        'slot_${start.toUtc().millisecondsSinceEpoch}',
      );

      await FirebaseFirestore.instance.runTransaction<void>((
        transaction,
      ) async {
        final snapshot = await transaction.get(reference);

        if (snapshot.exists) {
          throw StateError('This slot already exists.');
        }

        transaction.set(reference, {
          'startAt': Timestamp.fromDate(start),
          'endAt': Timestamp.fromDate(end),
          'status': 'available',
        });
      });

      _message('Slot added. Patients can now book this time.');
    } on StateError catch (error) {
      _message(error.message.toString());
    } on FirebaseException catch (error) {
      _message(
        error.code == 'permission-denied'
            ? 'Your profile must be approved and visible to add availability.'
            : 'Could not add slot (${error.code}). '
                  'Check your connection and retry.',
      );
    } catch (_) {
      _message('Could not add the slot. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _label(Timestamp start, Timestamp end) {
    final first = start.toDate().toLocal();
    final last = end.toDate().toLocal();
    final material = MaterialLocalizations.of(context);

    return '${material.formatMediumDate(first)}\n'
        '${TimeOfDay.fromDateTime(first).format(context)} – '
        '${TimeOfDay.fromDateTime(last).format(context)}';
  }

  Widget _slotList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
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

        final documents = snapshot.data!.docs;

        if (documents.isEmpty) {
          return const Center(
            child: Text('No upcoming slots. Add your first slot above.'),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 8),
          itemCount: documents.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final data = documents[index].data();
            final start = data['startAt'];
            final end = data['endAt'];

            if (start is! Timestamp || end is! Timestamp) {
              return const ListTile(title: Text('Invalid slot timing'));
            }

            final available = data['status'] == 'available';
            final reserved = data['status'] == 'reserved';

            return Card(
              color: AppColors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Icon(
                  available ? Icons.schedule : Icons.lock_outline,
                  color: AppColors.teal,
                ),
                trailing: available
                    ? IconButton(
                        tooltip: 'Remove availability',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final remove = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Remove this slot?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Keep'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Remove'),
                                ),
                              ],
                            ),
                          );
                          if (remove == true) {
                            try {
                              await documents[index].reference.delete();
                            } catch (_) {
                              _message(
                                'Unable to remove this slot. It may be reserved.',
                              );
                            }
                          }
                        },
                      )
                    : null,
                title: Text(
                  _label(start, end),
                  style: const TextStyle(height: 1.5),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    available
                        ? 'Available'
                        : reserved
                        ? 'Reserved'
                        : 'Unavailable',
                    style: TextStyle(
                      color: available
                          ? AppColors.teal
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _publish(List<DateTime> starts) async {
    if (_saving) throw StateError('Wait for the current save.');
    setState(() => _saving = true);
    try {
      final existing = await _slots
          .where('endAt', isGreaterThan: Timestamp.fromDate(starts.first))
          .get(const GetOptions(source: Source.server));
      final batch = FirebaseFirestore.instance.batch();
      int count = 0;
      for (final start in starts) {
        final end = start.add(const Duration(minutes: 30));
        final overlap = existing.docs.any((doc) {
          final a = doc.data()['startAt'], b = doc.data()['endAt'];
          return a is Timestamp &&
              b is Timestamp &&
              a.toDate().isBefore(end) &&
              b.toDate().isAfter(start);
        });
        if (overlap || !start.isAfter(DateTime.now())) continue;
        // Rules only permit creation here, so concurrent reservations cannot be overwritten.
        batch.set(_slots.doc('slot_${start.millisecondsSinceEpoch}'), {
          'startAt': Timestamp.fromDate(start),
          'endAt': Timestamp.fromDate(end),
          'status': 'available',
        });
        count++;
      }
      if (count == 0) {
        throw StateError(
          'No new slots. These times are already listed or have passed.',
        );
      }
      await batch.commit();
      _message('Added $count slots. Existing bookings were kept.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: const Text('Manage availability')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    'Your working hours',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const Text(
                    'Set when patients can book. Times use your device time zone.',
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickDate,
                    icon: const MedicoIcon(MedicoGlyph.calendarMuted),
                    label: Text(
                      MaterialLocalizations.of(context).formatFullDate(_day),
                    ),
                  ),
                  Card.outlined(
                    child: ExpansionTile(
                      title: const Text('Weekly schedule'),
                      childrenPadding: const EdgeInsets.all(12),
                      children: [
                        WeeklyAvailability(
                          key: ValueKey(_day),
                          first: _day,
                          publish: _publish,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Add a single 30-minute slot',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickTime,
                    icon: const MedicoIcon(MedicoGlyph.clock),
                    label: Text('Start: ${_time.format(context)}'),
                  ),
                  FilledButton(
                    onPressed: _saving ? null : _addSlot,
                    child: const Text('Add slot'),
                  ),
                  Text(
                    'Upcoming slots',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  _slotList(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
