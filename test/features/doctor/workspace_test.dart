import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/features/doctor/screens/doctor_application_screen.dart';
import 'package:medico/features/doctor/screens/doctor_dashboard_screen.dart';
import 'package:medico/features/doctor/widgets/weekly_availability.dart';
import 'package:medico/features/support/screens/help_screen.dart';
import 'package:medico/features/visit_assistant/screens/review_photo_screen.dart';

void main() {
  Future<void> open(WidgetTester t, Widget child) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder item) async {
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  test('Schedule skips past slots and uses only the selected days', () {
    final first = DateTime(2026, 12, 30);
    final result = proposedSlots(
      first,
      {0, 2},
      18,
      20,
      DateTime(2026, 12, 30, 9, 10),
    );
    expect(result, [
      DateTime(2026, 12, 30, 9, 30),
      DateTime(2027, 1, 1, 9),
      DateTime(2027, 1, 1, 9, 30),
    ]);
    expect(proposedSlots(first, {1}, 20, 19, first), isEmpty);
  });

  testWidgets('Weekly availability publishes only the chosen day', (t) async {
    final dates = <DateTime>[];
    final first = DateTime.now().add(const Duration(days: 1));
    await open(
      t,
      SingleChildScrollView(
        child: WeeklyAvailability(
          first: first,
          publish: (slots) async {
            dates.addAll(slots);
          },
        ),
      ),
    );
    await tap(t, find.byType(SwitchListTile).first);
    await tap(t, find.text('Save availability'));
    expect(dates.length, 16);
    expect(dates.first.hour, 9);
    expect(dates.last.hour, 16);
    expect(dates.last.minute, 30);
  });

  testWidgets('Doctor overview selects the earliest confirmed active visit', (
    t,
  ) async {
    var tab = 0;
    final now = DateTime.now();
    Map<String, dynamic> visit(String name, String status, int delta) => {
      'patientName': name,
      'patientId': 'example',
      'status': status,
      'startAt': Timestamp.fromDate(now.add(Duration(minutes: delta))),
      'endAt': Timestamp.fromDate(now.add(Duration(minutes: delta + 30))),
    };
    await open(
      t,
      DoctorOverview(
        doctorId: 'd',
        name: 'Dr Test',
        demo: true,
        onTab: (i) => tab = i,
        visits: Stream.value({
          'a': visit('Expired', 'confirmed', -60),
          'b': visit('Soon', 'confirmed', 5),
          'c': visit('Later', 'confirmed', 40),
          'd': visit('Waiting', 'requested', 1),
        }),
      ),
    );
    expect(find.text('Soon'), findsOneWidget);
    expect(find.text('Expired'), findsNothing);
    expect(find.text('Pending requests: 1'), findsOneWidget);
    await tap(t, find.text('Appointment requests'));
    expect(tab, 2);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Pending application cannot be submitted again', (t) async {
    await open(
      t,
      VerificationForm(
        data: const {'status': 'pending'},
        initialName: 'Test',
        submit: (_) async {},
      ),
    );
    expect(find.text('Review pending'), findsOneWidget);
    expect(find.text('Submit for verification'), findsNothing);
  });

  testWidgets('Resubmission uses trimmed verification data', (t) async {
    Map<String, dynamic>? sent;
    await open(
      t,
      SingleChildScrollView(
        child: VerificationForm(
          data: const {
            'status': 'rejected',
            'specialty': 'General',
            'registration': 'ABC',
            'qualification': 'Test',
          },
          initialName: '  Example  ',
          submit: (v) async {
            sent = v;
          },
        ),
      ),
    );
    await tap(t, find.text('Submit for verification'));
    expect(sent?['name'], 'Example');
    expect(sent?['registration'], 'ABC');
    expect(sent?.containsKey('status'), isFalse);
  });

  testWidgets('Plain complaint submits and clears the message', (t) async {
    Map<String, dynamic>? sent;
    await open(
      t,
      SingleChildScrollView(
        child: ComplaintForm(
          onSubmit: (data, image) async {
            sent = data;
            expect(image, isNull);
          },
        ),
      ),
    );
    await t.enterText(find.byType(TextField).first, 'Test issue');
    await t.enterText(find.byType(TextField).last, 'Example message');
    await tap(t, find.text('Submit complaint'));
    expect(sent?['message'], 'Example message');
    expect(find.text('Example message'), findsNothing);
  });

  testWidgets('Photo replacement and edits invalidate consent', (t) async {
    final bytes = img.encodeJpg(img.Image(width: 4, height: 4));
    await open(
      t,
      ReviewPhotoScreen(bytes, notes: 'Example', pick: (_) async => bytes),
    );
    final consent = find.byType(CheckboxListTile);
    await tap(t, consent);
    expect(t.widget<CheckboxListTile>(consent).value, isTrue);
    await tap(t, find.text('Choose another'));
    expect(t.widget<CheckboxListTile>(consent).value, isFalse);
    await tap(t, consent);
    await t.enterText(find.byType(TextFormField), 'Changed');
    await t.pump();
    expect(t.widget<CheckboxListTile>(consent).value, isFalse);
  });
}
