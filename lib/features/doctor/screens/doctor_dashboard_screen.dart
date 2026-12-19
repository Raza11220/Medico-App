import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/features/doctor/screens/patient_history_screen.dart';
import 'package:medico/features/video_call/screens/video_lobby_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor/screens/appointment_requests_screen.dart';
import 'package:medico/features/doctor/screens/doctor_availability_screen.dart';
import 'package:medico/features/doctor/screens/doctor_settings_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
  });

  final String doctorId;
  final String doctorName;
  final bool isDemo;

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int tab = 0;
  void select(int value) => setState(() => tab = value);
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && tab != 0) select(0);
    },
    child: Scaffold(
      body: KeyedSubtree(
        key: ValueKey(widget.doctorId),
        child: switch (tab) {
          1 => DoctorAvailabilityScreen(doctorId: widget.doctorId),
          2 => Scaffold(
            appBar: AppBar(title: const Text('Appointment requests')),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: AppointmentRequestsScreen(doctorId: widget.doctorId),
                ),
              ),
            ),
          ),
          3 => DoctorSettingsScreen(widget.doctorId),
          _ => Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: const Text('Doctor dashboard'),
              actions: [
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: signOut,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: SafeArea(
              child: DoctorOverview(
                doctorId: widget.doctorId,
                name: widget.doctorName,
                demo: widget.isDemo,
                onTab: select,
              ),
            ),
          ),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: select,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xffddf3f3),
        destinations: const [
          NavigationDestination(
            icon: MedicoIcon(MedicoGlyph.homeMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: MedicoIcon(MedicoGlyph.calendarMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.calendar),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: MedicoIcon(MedicoGlyph.fileMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.file),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: MedicoIcon(MedicoGlyph.personMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.person),
            label: 'Profile',
          ),
        ],
      ),
    ),
  );
}

class DoctorOverview extends StatefulWidget {
  const DoctorOverview({
    super.key,
    required this.doctorId,
    required this.name,
    required this.demo,
    required this.onTab,
    this.visits,
  });
  final String doctorId, name;
  final bool demo;
  final ValueChanged<int> onTab;
  final Stream<Map<String, DocumentData>>? visits;
  @override
  State<DoctorOverview> createState() => _DoctorOverviewState();
}

class _DoctorOverviewState extends State<DoctorOverview> {
  late final Timer timer;
  late final visits =
      widget.visits ??
      db
          .collection('appointments')
          .where('doctorId', isEqualTo: widget.doctorId)
          .snapshots()
          .map((s) => {for (final doc in s.docs) doc.id: doc.data()});

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Widget _metric(String title, int value) => Expanded(
    child: Card.outlined(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value.toString().padLeft(2, '0'),
              style: const TextStyle(
                color: AppColors.teal,
                fontWeight: FontWeight.bold,
                fontSize: 26,
              ),
            ),
            Text(title),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: visits,
    builder: (context, snapshot) {
      final now = DateTime.now();
      final greeting = now.hour < 12
          ? 'Good morning'
          : now.hour < 17
          ? 'Good afternoon'
          : 'Good evening';
      final docs = snapshot.data ?? <String, DocumentData>{};
      final pending = docs.values
          .where((v) => v['status'] == 'requested')
          .length;
      final active =
          docs.entries.where((entry) {
            final v = entry.value;
            return v['status'] == 'confirmed' &&
                v['startAt'] is Timestamp &&
                v['endAt'] is Timestamp &&
                (v['endAt'] as Timestamp).toDate().isAfter(now);
          }).toList()..sort(
            (a, b) => (a.value['startAt'] as Timestamp).compareTo(
              b.value['startAt'] as Timestamp,
            ),
          );
      final next = active.firstOrNull;
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                '$greeting, ${widget.name}',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(MaterialLocalizations.of(context).formatFullDate(now)),
              if (widget.demo)
                const Text('Demo account. No real consultations.'),
              const SizedBox(height: 16),
              if (snapshot.hasError)
                const Text('Could not load appointments. Reopen Home to retry.')
              else if (!snapshot.hasData)
                const LinearProgressIndicator()
              else ...[
                Row(
                  children: [
                    _metric('Upcoming visits', active.length),
                    _metric('New requests', pending),
                  ],
                ),
                const SizedBox(height: 12),
                if (next != null)
                  Card(
                    color: AppColors.navy,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Text(
                            'UP NEXT   ${formatVisitTime(context, next.value['startAt'])}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            next.value['patientName'] ?? 'Patient',
                            style: const TextStyle(
                              fontSize: 24,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            'Video consultation',
                            style: TextStyle(color: Colors.white),
                          ),
                          if (next.value['patientId'] is String)
                            FilledButton(
                              onPressed: () => pushScreen(
                                context,
                                PatientHistoryScreen(
                                  visitId: next.key,
                                  visit: next.value,
                                ),
                              ),
                              child: const Text('Open patient history'),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  const Card.outlined(
                    child: ListTile(title: Text('No upcoming consultations')),
                  ),
              ],
              const SizedBox(height: 12),
              ActionTile(
                'Appointment requests',
                snapshot.hasData
                    ? 'Pending requests: $pending'
                    : 'Review bookings',
                Icons.event_note,
                () => widget.onTab(2),
              ),
              ActionTile(
                'Manage availability',
                'Set your consultation hours',
                Icons.calendar_today_outlined,
                () => widget.onTab(1),
              ),
              if (next != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => pushScreen(
                    context,
                    VideoLobbyScreen(appointmentId: next.key),
                  ),
                  child: const Text('Join consultation'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
