import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/features/appointments/screens/appointment_details_screen.dart';
import 'package:medico/features/appointments/screens/choose_date_screen.dart';
import 'package:medico/features/appointments/screens/choose_time_screen.dart';
import 'package:medico/features/doctor_directory/screens/doctor_profile_screen.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget screen) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: screen));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'specialty and typed search combine before opening the correct profile',
    (tester) async {
      await open(
        tester,
        DoctorSearchScreen(
          directory: Stream.value({
            'family': {
              'name': 'Dr Ali',
              'specialty': 'Family medicine',
              'consultationFee': 1400,
            },
            'heart': {
              'name': 'Dr Sara',
              'specialty': 'Cardiology',
              'consultationFee': 2300,
            },
          }),
        ),
      );
      await tester.tap(find.text('Heart'));
      await tester.pumpAndSettle();
      expect(find.text('Dr Ali'), findsNothing);
      expect(find.text('PKR 2300'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Ali');
      await tester.pumpAndSettle();
      expect(find.textContaining('No matching doctors'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View profile'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DoctorProfileScreen>(find.byType(DoctorProfileScreen))
            .doctorId,
        'heart',
      );
    },
  );
  testWidgets(
    'reschedule clears stale times and only enables review for a live selection',
    (tester) async {
      final stream = StreamController<List<VisitSlot>>();
      addTearDown(stream.close);
      final date = DateTime.now().add(const Duration(days: 2));
      VisitSlot make(String id, int offset) {
        final start = DateTime(date.year, date.month, date.day + offset, 10);
        return (
          id: id,
          start: Timestamp.fromDate(start),
          end: Timestamp.fromDate(start.add(const Duration(minutes: 30))),
        );
      }

      final a = make('first', 0), b = make('next', 1);
      stream.add([a, b]);
      await open(
        tester,
        ChooseDateScreen(
          doctorId: 'doc',
          doctorName: 'Dr Sara',
          isDemo: false,
          replaceId: 'old',
          fee: 'PKR 2300',
          availability: stream.stream,
        ),
      );
      expect(find.text('Reschedule visit'), findsOneWidget);
      Future<bool> enabled() async {
        // The narrow viewport builds the last ListView children on demand.
        final review = find.widgetWithText(FilledButton, 'Review booking');
        final list = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(review, 150, scrollable: list);
        await tester.pumpAndSettle();
        final active = tester.widget<FilledButton>(review).onPressed != null;
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        return active;
      }

      expect(await enabled(), isFalse);
      await tester.tap(find.byKey(const ValueKey('first')));
      await tester.pumpAndSettle();
      expect(await enabled(), isTrue);
      final nextDate = find.byKey(
        ValueKey(DateUtils.dateOnly(b.start.toDate())),
      );
      await tester.ensureVisible(nextDate);
      await tester.pumpAndSettle();
      await tester.tap(nextDate);
      await tester.pumpAndSettle();
      expect(await enabled(), isFalse);
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pumpAndSettle();
      expect(await enabled(), isTrue);
      stream.add([a]);
      await tester.pumpAndSettle();
      expect(await enabled(), isFalse);
      expect(find.textContaining('no longer available'), findsOneWidget);
    },
  );
  testWidgets('appointment status never presents a request as confirmed', (
    tester,
  ) async {
    for (final status in ['requested', 'confirmed', 'cancelled']) {
      await open(
        tester,
        Scaffold(
          body: AppointmentHeader(
            appointment: {
              'status': status,
              'startAt': Timestamp.now(),
              'patientName': 'Ali',
            },
          ),
        ),
      );
      expect(
        find.text('Appointment confirmed'),
        status == 'confirmed' ? findsOneWidget : findsNothing,
      );
    }
  });
}
