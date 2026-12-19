import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class BookingSummaryScreen extends StatelessWidget {
  const BookingSummaryScreen(
    this.name,
    this.slot,
    this.fee,
    this.currency, {
    super.key,
    this.reschedule = false,
  });
  final bool reschedule;
  final String name, currency;
  final DocumentData slot;
  final num fee;

  @override
  Widget build(BuildContext context) => ScreenLayout('Booking summary', [
    ActionTile(
      name,
      formatVisitTime(context, slot['startAt']),
      Icons.calendar_month,
      null,
    ),
    Text(
      'Consultation fee \u2022 $currency $fee',
      style: Theme.of(context).textTheme.titleLarge,
    ),
    if (reschedule)
      const Text(
        'Submitting cancels the previous visit and requests a new time. Your previous confirmation will not transfer.',
      ),
    const Text(
      'Your name will be shared with this doctor. The appointment is pending until the doctor accepts.',
    ),
    FilledButton(
      onPressed: () => Navigator.pop(context, true),
      child: const Text('Request appointment'),
    ),
  ]);
}
