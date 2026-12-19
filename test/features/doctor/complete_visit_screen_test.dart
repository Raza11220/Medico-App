import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/features/doctor/screens/complete_visit_screen.dart';
import 'package:medico/features/doctor/screens/doctor_availability_screen.dart';

void main() {
  const label = 'Issue summary and close visit';
  final submit = find.widgetWithText(FilledButton, label);

  Widget visit(DateTime? start) => MaterialApp(
    home: CompleteVisitScreen('test-visit', {
      'patientName': 'Test patient',
      'startAt': start == null ? null : Timestamp.fromDate(start),
    }),
  );

  testWidgets('Future visit unlocks automatically and keeps both drafts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      visit(DateTime.now().toUtc().add(const Duration(minutes: 2))),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Test summary');
    await tester.enterText(find.byType(TextFormField).last, 'Test note');
    final preview = find.text('Preview draft');
    await tester.ensureVisible(preview);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(find.textContaining('Issuing unlocks at'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Visit scheduled for later'), findsOneWidget);
    expect(find.text('Finalize visit?'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Preview draft'));
    await tester.pumpAndSettle();
    expect(find.text('Draft preview'), findsOneWidget);
    expect(find.text('Medico | DRAFT - NOT ISSUED'), findsOneWidget);
    expect(find.text('Test summary'), findsOneWidget);
    expect(find.text('Test note'), findsOneWidget);
    expect(find.text('Print or save PDF'), findsOneWidget);
    Navigator.of(tester.element(find.text('Draft preview'))).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.pump(const Duration(minutes: 2));
    await tester.ensureVisible(submit);
    expect(preview, findsOneWidget);
    expect(find.textContaining('Issuing unlocks at'), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(find.text('Test summary'), findsOneWidget);
    expect(find.text('Test note'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Finalize visit?'), findsOneWidget);
  });

  testWidgets('Started visits can be finalized immediately', (tester) async {
    await tester.pumpWidget(
      visit(DateTime.now().subtract(const Duration(minutes: 1))),
    );
    final before = tester.getCenter(submit);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.getCenter(submit), before);
    expect(find.text('Preview draft'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
  });

  testWidgets('Missing start time keeps submission disabled', (tester) async {
    await tester.pumpWidget(visit(null));
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.text('Preview draft'), findsNothing);
    expect(find.textContaining('Start time unavailable'), findsOneWidget);
  });

  testWidgets('Leaving a future visit cancels its timer', (tester) async {
    await tester.pumpWidget(visit(DateTime.now().add(const Duration(days: 1))));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(days: 1));
    expect(tester.takeException(), isNull);
  });

  test(
    'Availability defaults to the next future half-hour including midnight',
    () {
      expect(
        nextSlotStart(DateTime.utc(2026, 12, 14, 9, 34)),
        DateTime.utc(2026, 12, 14, 10),
      );
      expect(
        nextSlotStart(DateTime.utc(2026, 12, 14, 10)),
        DateTime.utc(2026, 12, 14, 10, 30),
      );
      expect(
        nextSlotStart(DateTime.utc(2026, 12, 14, 23, 59)),
        DateTime.utc(2026, 12, 15),
      );
    },
  );
}
