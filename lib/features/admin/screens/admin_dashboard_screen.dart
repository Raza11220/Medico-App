import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/admin/screens/appointment_management_screen.dart';
import 'package:medico/features/admin/screens/doctor_management_screen.dart';
import 'package:medico/features/admin/screens/patient_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenLayout('Administration', [
    Text('Clinic overview', style: Theme.of(context).textTheme.headlineSmall),
    for (final (group, label, icon, page) in [
      (
        'doctors',
        'Doctors',
        Icons.medical_services_outlined,
        const DoctorManagementScreen(),
      ),
      (
        'users',
        'Accounts',
        Icons.people_outline,
        const PatientManagementScreen(),
      ),
      (
        'appointments',
        'Appointments',
        Icons.calendar_today_outlined,
        const AppointmentManagementScreen(),
      ),
    ])
      FutureBuilder<AggregateQuerySnapshot>(
        future: db.collection(group).count().get(),
        builder: (_, s) => ActionTile(
          label,
          s.hasData ? '${s.data!.count} total' : 'View records',
          icon,
          () => pushScreen(context, page),
        ),
      ),
    AsyncButton('Sign out', signOut),
  ]);
}
