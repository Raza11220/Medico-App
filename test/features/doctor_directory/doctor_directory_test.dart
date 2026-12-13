import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/features/doctor_directory/screens/search_filters_screen.dart';
import 'package:medico/features/doctor_directory/utils/doctor_fields.dart';

void main() {
  testWidgets('Fee filter rejects negative amounts', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchFiltersScreen(null)));
    await tester.enterText(find.byType(TextFormField), '-1');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    expect(find.text('Enter a fee or clear the filter.'), findsOneWidget);
  });

  test('Directory shows currency and handles missing fee', () {
    expect(doctorFee({'consultationFee': 1500}), 'PKR 1500');
    expect(doctorFee({'consultationFee': 42, 'currency': 'GBP'}), 'GBP 42');
    expect(doctorFee({}), 'Fee not provided');
  });
  testWidgets('Fee filter returns the entered maximum', (tester) async {
    int? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<int>(
                MaterialPageRoute(
                  builder: (_) => const SearchFiltersScreen(null),
                ),
              );
            },
            child: const Text('Filters'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '1800');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(result, 1800);
  });
}
