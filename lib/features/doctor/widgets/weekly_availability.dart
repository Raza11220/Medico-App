import 'package:material_ui/material_ui.dart';
import 'package:medico/core/widgets/async_button.dart';

List<DateTime> proposedSlots(
  DateTime first,
  Set<int> days,
  int start,
  int end,
  DateTime now,
) {
  final slots = <DateTime>[];
  for (final offset in days) {
    for (int half = start; half < end; half++) {
      final time = DateTime(
        first.year,
        first.month,
        first.day + offset,
        half ~/ 2,
        half % 2 * 30,
      );
      if (time.isAfter(now) &&
          time.hour == half ~/ 2 &&
          time.minute == half % 2 * 30) {
        slots.add(time);
      }
    }
  }
  return slots..sort();
}

class WeeklyAvailability extends StatefulWidget {
  const WeeklyAvailability({
    super.key,
    required this.first,
    required this.publish,
  });
  final DateTime first;
  final Future<void> Function(List<DateTime>) publish;
  @override
  State<WeeklyAvailability> createState() => _WeeklyAvailabilityState();
}

class _WeeklyAvailabilityState extends State<WeeklyAvailability> {
  final days = <int>{};
  int start = 18, end = 34;
  bool saving = false;
  String label(int half) => half == 48
      ? 'Midnight'
      : TimeOfDay(hour: half ~/ 2, minute: half % 2 * 30).format(context);

  Widget selector(
    String title,
    int value,
    Iterable<int> choices,
    ValueChanged<int> change,
  ) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: title),
    items: [
      for (final half in choices)
        DropdownMenuItem(value: half, child: Text(label(half))),
    ],
    onChanged: (v) {
      if (v != null) setState(() => change(v));
    },
  );

  @override
  Widget build(BuildContext context) {
    final first = widget.first;
    final slots = proposedSlots(first, days, start, end, DateTime.now());
    return AbsorbPointer(
      absorbing: saving,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Choose dates for this week only. Existing and reserved slots stay unchanged.',
          ),
          Row(
            children: [
              Expanded(
                child: selector(
                  'Start',
                  start,
                  List.generate(48, (i) => i),
                  (v) => start = v,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: selector(
                  'End',
                  end,
                  List.generate(48, (i) => i + 1),
                  (v) => end = v,
                ),
              ),
            ],
          ),
          if (end <= start) const Text('Choose an end time after the start.'),
          for (var i = 0; i < 7; i++)
            Card.outlined(
              color: Colors.white,
              child: SwitchListTile(
                title: Text(
                  MaterialLocalizations.of(context).formatMediumDate(
                    DateTime(first.year, first.month, first.day + i),
                  ),
                ),
                subtitle: Text(
                  days.contains(i)
                      ? '${label(start)} - ${label(end)}'
                      : 'No new slots',
                ),
                value: days.contains(i),
                onChanged: (enabled) => setState(() {
                  if (enabled) {
                    days.add(i);
                  } else {
                    days.remove(i);
                  }
                }),
              ),
            ),
          Text('${slots.length} proposed 30-minute slots'),
          const SizedBox(height: 10),
          AsyncButton('Save availability', () async {
            if (slots.isEmpty) {
              throw StateError('Select at least one future time.');
            }
            setState(() => saving = true);
            try {
              await widget.publish(slots);
              if (mounted) days.clear();
            } finally {
              if (mounted) setState(() => saving = false);
            }
          }),
        ],
      ),
    );
  }
}
