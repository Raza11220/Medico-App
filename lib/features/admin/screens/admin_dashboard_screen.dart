import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/admin/screens/appointment_management_screen.dart';
import 'package:medico/features/admin/screens/complaints_management_screen.dart';
import 'package:medico/features/admin/screens/doctor_management_screen.dart';
import 'package:medico/features/admin/screens/patient_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const sections = [
    (
      'Doctor verification',
      Icons.medical_services_outlined,
      DoctorManagementScreen(),
    ),
    ('User management', Icons.people_outline, PatientManagementScreen()),
    ('Complaints', Icons.support_agent, ComplaintsManagementScreen()),
    (
      'Appointments',
      Icons.calendar_today_outlined,
      AppointmentManagementScreen(),
    ),
  ];
  int selected = 0;
  late var counts = _loadCounts();
  List<Future<AggregateQuerySnapshot>> _loadCounts() => [
    db.collection('doctorApplications').where('status', isEqualTo: 'pending'),
    db.collection('users'),
    db.collection('complaints').where('status', isEqualTo: 'Open'),
    db.collection('appointments').where('status', isEqualTo: 'completed'),
  ].map((q) => q.count().get()).toList();
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    void open(int index) {
      if (wide) {
        setState(() {
          selected = index;
          if (index == 0) counts = _loadCounts();
        });
      } else {
        pushScreen(context, sections[index - 1].$3).then((_) {
          if (mounted) setState(() => counts = _loadCounts());
        });
      }
    }

    final overview = ScreenLayout('Admin dashboard', [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xff092D53),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            MedicoIcon(MedicoGlyph.shieldWhite),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Clinic overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
      for (final (i, item) in sections.indexed)
        FutureBuilder<AggregateQuerySnapshot>(
          future: counts[i],
          builder: (_, snapshot) {
            final label = const [
              'pending applications',
              'accounts',
              'open complaints',
              'completed visits',
            ][i];
            return ActionTile(
              item.$1,
              snapshot.hasData
                  ? '${snapshot.data!.count} $label'
                  : 'View records',
              item.$2,
              () => open(i + 1),
            );
          },
        ),
      if (!wide) AsyncButton('Sign out', signOut),
    ]);
    if (!wide) return overview;
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 232,
            color: const Color(0xff092D53),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  const ListTile(
                    title: Text(
                      'Medico',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Admin workspace',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  for (final (i, title) in [
                    'Overview',
                    for (final item in sections) item.$1,
                  ].indexed)
                    ListTile(
                      selected: selected == i,
                      selectedTileColor: const Color(0xff185074),
                      textColor: Colors.white,
                      selectedColor: Colors.white,
                      title: Text(title),
                      onTap: () => open(i),
                    ),
                  const SizedBox(height: 24),
                  AsyncButton('Sign out', signOut),
                ],
              ),
            ),
          ),
          Expanded(child: selected == 0 ? overview : sections[selected - 1].$3),
        ],
      ),
    );
  }
}
