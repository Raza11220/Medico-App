import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => ScreenLayout('Earnings summary', [
    const Text(
      'Gross fees for completed visits. Payment collection is tracked separately. Older visits without a recorded fee are excluded.',
    ),
    FirestoreList(
      db.collection('appointments').where('doctorId', isEqualTo: id),
      'No visits yet.',
      (d) {
        final a = d.data();
        if (a['status'] != 'completed') return const SizedBox.shrink();
        return ActionTile(
          formatVisitTime(context, a['startAt']),
          a['fee'] == null ? 'No fee recorded' : "${a['currency']} ${a['fee']}",
          Icons.receipt_long,
          null,
        );
      },
      header: (docs) {
        final totals = <String, num>{};
        for (final doc in docs) {
          final d = doc.data();
          if (d['status'] == 'completed' && d['fee'] is num) {
            totals.update(
              d['currency'] ?? 'PKR',
              (v) => v + (d['fee'] as num),
              ifAbsent: () => d['fee'],
            );
          }
        }
        return Text(
          totals.isEmpty
              ? 'No recorded fees'
              : totals.entries.map((e) => '${e.key} ${e.value}').join(' · '),
          style: Theme.of(context).textTheme.headlineMedium,
        );
      },
    ),
  ]);
}
