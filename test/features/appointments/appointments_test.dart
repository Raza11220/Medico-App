import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/features/appointments/screens/booking_complete_screen.dart';
import 'package:medico/features/appointments/screens/booking_summary_screen.dart';

void main() {
  testWidgets('Review shows price before requesting a slot', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BookingSummaryScreen(
          'Dr Example',
          {'startAt': Timestamp.now()},
          1250,
          'PKR',
        ),
      ),
    );
    expect(find.textContaining('PKR 1250'), findsOneWidget);
    expect(find.text('Request appointment'), findsOneWidget);
  });

  testWidgets(
    'Reschedule explains that the previous confirmation will not transfer',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BookingSummaryScreen(
            'Dr Example',
            {'startAt': Timestamp.now()},
            1250,
            'PKR',
            reschedule: true,
          ),
        ),
      );
      expect(find.textContaining('Submitting cancels'), findsOneWidget);
    },
  );
  testWidgets(
    'Booking receipt distinguishes pending requests from confirmed visits',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: BookingCompleteScreen('visit-1', false)),
        ),
      );
      expect(find.text('Request received'), findsOneWidget);
      expect(find.text('Reference: visit-1'), findsOneWidget);
      expect(find.textContaining('wait for the doctor'), findsOneWidget);
    },
  );
}
