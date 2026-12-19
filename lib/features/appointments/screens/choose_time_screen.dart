import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';

typedef VisitSlot = ({String id, Timestamp start, Timestamp end});

class ChooseTimeScreen extends StatelessWidget {
  const ChooseTimeScreen({
    super.key,
    required this.slots,
    required this.selected,
    required this.onSelected,
  });
  final List<VisitSlot> slots;
  final VisitSlot? selected;
  final ValueChanged<VisitSlot>? onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Available times',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const Text(
        'Shown in your local time zone',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final slot in slots)
            ChoiceChip(
              key: ValueKey(slot.id),
              selected: slot == selected,
              selectedColor: Theme.of(context).colorScheme.primary,
              backgroundColor: Colors.white,
              showCheckmark: false,
              labelStyle: TextStyle(
                color: slot == selected ? Colors.white : AppColors.navy,
                fontWeight: FontWeight.w600,
              ),
              label: Text(
                TimeOfDay.fromDateTime(slot.start.toDate().toLocal())
                    .format(context),
              ),
              onSelected: onSelected == null ? null : (_) => onSelected!(slot),
            ),
        ],
      ),
    ],
  );
}
