import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/patient/screens/patient_profile_screen.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: child));
    await tester.pumpAndSettle();
  }

  testWidgets('Reset trims email and keeps neutral confirmation visible', (
    tester,
  ) async {
    String? address;
    await show(
      tester,
      ResetPasswordScreen(
        fromSettings: true,
        sendLink: (value) async {
          address = value;
        },
      ),
    );
    await tester.enterText(find.byType(TextField), '  test@example.com  ');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(address, 'test@example.com');
    expect(find.textContaining('If an account exists'), findsOneWidget);
    expect(find.text('Back to settings'), findsOneWidget);
  });

  testWidgets('Mark all read only sends unread IDs from the selected filter', (
    tester,
  ) async {
    final writes = <List<String>>[];
    await show(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: NotificationInbox(
            notices: const {
              'a': {'title': 'Appointment confirmed', 'read': false},
              'b': {'title': 'New consultation message', 'read': false},
              'c': {'title': 'Appointment completed', 'read': true},
              'd': {
                'title': 'Upcoming appointment within 15 minutes',
                'read': false,
              },
            },
            markRead: (ids) async {
              writes.add(ids);
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Appointments'));
    await tester.pumpAndSettle();
    expect(find.text('New consultation message'), findsNothing);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(writes.single, ['a', 'd']);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New consultation message'));
    await tester.pumpAndSettle();
    expect(writes.last, ['b']);
  });

  testWidgets('Profile initials and edit shortcut work without a photo', (
    tester,
  ) async {
    var edited = false;
    await show(
      tester,
      Scaffold(
        body: PatientIdentity(
          name: 'Ali Khan',
          email: 'test@example.com',
          onTap: () => edited = true,
        ),
      ),
    );
    expect(find.text('AK'), findsOneWidget);
    await tester.tap(find.text('Ali Khan'));
    expect(edited, isTrue);
  });

  testWidgets('A saved summary without medication stays a summary', (
    tester,
  ) async {
    await show(
      tester,
      const ConsultationSummaryScreen({
        'summary': 'Test summary',
        'prescription': '  ',
        'patientId': 'test',
      }),
    );
    expect(find.text('Consultation summary'), findsOneWidget);
    expect(find.text('None issued'), findsOneWidget);
    expect(find.text('Print or save PDF'), findsOneWidget);
  });

  testWidgets('Issued prescription displays content without draft warnings', (
    tester,
  ) async {
    await show(
      tester,
      const ConsultationSummaryScreen({
        'summary': 'Test summary',
        'prescription': 'Test content',
        'patientId': 'test',
      }),
    );
    expect(find.text('E-prescription'), findsOneWidget);
    expect(find.text('Test content'), findsOneWidget);
    expect(find.textContaining('DRAFT'), findsNothing);
  });
}
