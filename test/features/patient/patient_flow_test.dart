import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/features/patient/screens/edit_patient_profile_screen.dart';
import 'package:medico/features/patient/widgets/patient_overview.dart';
import 'package:medico/features/visit_assistant/screens/guidance_screen.dart';
import 'package:medico/features/visit_assistant/screens/visit_assistant_screen.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget page) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('patient overview opens the symptom checker on a narrow phone', (
    tester,
  ) async {
    await open(
      tester,
      const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: PatientOverview(
            firstName: 'Ali',
            upcomingVisit: Text('Upcoming visit'),
          ),
        ),
      ),
    );
    await tap(tester, find.text('Check symptoms'));
    expect(find.byType(VisitAssistantScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing symptoms or duration clears AI consent', (
    tester,
  ) async {
    await open(tester, const VisitAssistantScreen());
    final consent = find.byType(CheckboxListTile);
    await tap(tester, consent);
    expect(tester.widget<CheckboxListTile>(consent).value, isTrue);
    await tap(tester, find.text('Cough'));
    expect(tester.widget<CheckboxListTile>(consent).value, isFalse);
    await tap(tester, consent);
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text('A few days').last);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(consent).value, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile edits preserve the name after changing gender', (
    tester,
  ) async {
    await open(
      tester,
      const EditPatientProfileScreen({
        'name': 'Ali',
        'dob': '1990-03-15',
      }, photo: SizedBox.shrink()),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Test name');
    await tap(tester, find.text('Other'));
    expect(find.text('Test name'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Other'))
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('guidance shows selections and returns to edit symptoms', (
    tester,
  ) async {
    await open(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const GuidanceScreen(
                  'Sample question',
                  symptoms: ['Cough'],
                  duration: 'A few days',
                ),
              ),
            ),
            child: const Text('Start'),
          ),
        ),
      ),
    );
    await tap(tester, find.text('Start'));
    expect(find.textContaining('Cough'), findsOneWidget);
    final edit = find.text('Edit symptoms');
    await tester.scrollUntilVisible(
      edit,
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, edit);
    expect(find.text('Start'), findsOneWidget);
  });
}
