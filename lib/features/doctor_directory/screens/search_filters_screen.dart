import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class SearchFiltersScreen extends StatefulWidget {
  const SearchFiltersScreen(this.maximum, {super.key});
  final int? maximum;

  @override
  State<SearchFiltersScreen> createState() => _SearchFiltersScreenState();
}

class _SearchFiltersScreenState extends State<SearchFiltersScreen> {
  late String value = widget.maximum?.toString() ?? '';

  @override
  Widget build(BuildContext context) => ScreenLayout('Search filters', [
    buildTextField(
      'Maximum fee in PKR',
      (s) => value = s,
      initial: value,
      number: true,
      limit: 7,
    ),
    AsyncButton('Apply', () async {
      final n = int.tryParse(value);
      if (n == null || n < 0) {
        throw StateError('Enter a fee or clear the filter.');
      }
      Navigator.pop(context, n);
    }),
    TextButton(
      onPressed: () => Navigator.pop(context, -1),
      child: const Text('Clear fee filter'),
    ),
  ]);
}
