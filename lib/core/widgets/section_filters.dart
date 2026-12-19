import 'package:material_ui/material_ui.dart';

class SectionFilters<T> extends StatelessWidget {
  const SectionFilters({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: [
      for (final entry in options.entries)
        ChoiceChip(
          showCheckmark: false,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 3),
          backgroundColor: const Color(0xFFE1F4FA),
          selectedColor: Theme.of(context).colorScheme.primary,
          label: Text(
            entry.value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected == entry.key
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          selected: selected == entry.key,
          onSelected: (_) => onChanged(entry.key),
        ),
    ],
  );
}
