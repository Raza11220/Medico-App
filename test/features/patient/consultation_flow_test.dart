import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/core/widgets/section_filters.dart';
import 'package:medico/features/chat/screens/appointment_chat_screen.dart';
import 'package:medico/features/patient/screens/my_appointments_screen.dart';
import 'package:medico/features/records/screens/medical_records_screen.dart';
import 'package:medico/features/video_call/screens/video_call_screen.dart';

void main() {
  test('Only active and future bookings appear under Upcoming', () {
    final now = DateTime(2026, 12, 19);
    VisitGroup group(String status, int minutes) => visitGroup({
      'status': status,
      'endAt': Timestamp.fromDate(now.add(Duration(minutes: minutes))),
    }, now);
    expect(group('requested', 10), VisitGroup.upcoming);
    expect(group('confirmed', 1), VisitGroup.upcoming);
    expect(group('confirmed', 0), VisitGroup.past);
    expect(group('completed', -10), VisitGroup.completed);
    expect(group('rejected', 20), VisitGroup.cancelled);
    expect(group('cancelled', -10), VisitGroup.cancelled);
  });

  test('Summary without medication is excluded from prescriptions', () {
    expect(hasPrescription({'prescription': '  '}), isFalse);
    expect(hasPrescription({}), isFalse);
    expect(hasPrescription({'prescription': 'Example'}), isTrue);
  });

  Future<void> show(WidgetTester tester, Widget body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: body),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Record filters and document action respond on small phones', (
    tester,
  ) async {
    var selected = RecordFilter.all;
    var opened = false;
    await show(
      tester,
      Column(
        children: [
          SectionFilters(
            options: const {
              RecordFilter.all: 'All',
              RecordFilter.prescriptions: 'Prescriptions',
              RecordFilter.reports: 'Reports',
            },
            selected: selected,
            onChanged: (value) => selected = value,
          ),
          RecordCard(
            title: 'Lab report',
            date: '19 Dec',
            open: () => opened = true,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Reports'));
    expect(selected, RecordFilter.reports);
    await tester.tap(find.text('View document'));
    expect(opened, isTrue);
  });

  testWidgets('Only outgoing messages have delivery metadata', (tester) async {
    await show(
      tester,
      const Column(
        children: [
          ConsultationBubble(
            mine: true,
            text: 'Hello',
            time: '10 AM',
            read: true,
          ),
          ConsultationBubble(mine: false, text: 'Welcome', time: '11 AM'),
          ConsultationBubble(
            mine: true,
            text: 'Thanks',
            time: '',
            pending: true,
          ),
        ],
      ),
    );
    expect(find.textContaining('Read'), findsOneWidget);
    expect(find.text('11 AM'), findsOneWidget);
    expect(find.text('Sending'), findsOneWidget);
  });

  testWidgets('Call controls keep hang up available during setup', (
    tester,
  ) async {
    var left = false;
    var chat = false;
    Widget controls(bool enabled) => Column(
      children: [
        const Expanded(
          child: ConsultationStage(
            remote: ColoredBox(color: Colors.black),
            local: ColoredBox(color: Colors.blue),
          ),
        ),
        CallControls(
          muted: false,
          cameraOff: false,
          mic: null,
          camera: null,
          chat: enabled ? () => chat = true : null,
          leave: () => left = true,
        ),
      ],
    );
    await show(tester, controls(false));
    await tester.tap(find.byTooltip('Open consultation chat'));
    expect(chat, isFalse);
    await tester.tap(find.byTooltip('Leave call'));
    expect(left, isTrue);
    await show(tester, controls(true));
    await tester.tap(find.byTooltip('Open consultation chat'));
    expect(chat, isTrue);
    expect(find.text('You'), findsOneWidget);
  });
}
