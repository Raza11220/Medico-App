import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/features/admin/screens/patient_management_screen.dart';
import 'package:medico/features/doctor/screens/complete_visit_screen.dart';

void main() {
  test('Admin search matches name or ID without case sensitivity', () {
    expect(matchesAccount('UID123', 'Test User', ' test '), isTrue);
    expect(matchesAccount('UID123', 'Test User', 'uid12'), isTrue);
    expect(matchesAccount('UID123', 'Test User', 'other'), isFalse);
  });
  testWidgets(
    'Inserting medication preserves existing prescription in preview',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CompleteVisitScreen('visit', {
            'patientName': 'Patient',
            'startAt': Timestamp.now(),
          }),
        ),
      );
      await tester.enterText(find.byType(TextFormField).first, 'Assessment');
      await tester.enterText(
        find.byType(TextFormField).last,
        'Previous instruction',
      );
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add medicine'));
      await tester.pumpAndSettle();
      final insert = find.widgetWithText(FilledButton, 'Insert medicine');
      expect(tester.widget<FilledButton>(insert).onPressed, isNull);
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.first, 'Test item');
      await tester.enterText(fields.last, 'Sample instructions');
      await tester.pumpAndSettle();
      await tester.tap(insert);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Preview draft'));
      await tester.tap(find.text('Preview draft'));
      await tester.pumpAndSettle();
      expect(
        find.text('Previous instruction\nTest item - Sample instructions'),
        findsOneWidget,
      );
    },
  );
}
