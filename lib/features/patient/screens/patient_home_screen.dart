import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/patient/screens/my_appointments_screen.dart';
import 'package:medico/features/patient/screens/patient_profile_screen.dart';
import 'package:medico/features/patient/widgets/upcoming_visit.dart';
import 'package:medico/features/records/screens/medical_records_screen.dart';
import 'package:medico/features/patient/widgets/patient_overview.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key, required this.user});

  final User user;

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int _selectedIndex = 0;
  String get _name {
    final name = widget.user.displayName?.trim() ?? '';
    return name.isEmpty ? 'Patient' : name.split(RegExp(r'\s+')).first;
  }

  Widget _selectedPage() => switch (_selectedIndex) {
    2 => MyAppointmentsScreen(user: widget.user),
    3 => const MedicalRecordsScreen(),
    4 => PatientProfileScreen(
      openRecords: () => setState(() => _selectedIndex = 3),
    ),
    _ => PatientOverview(
      firstName: _name,
      upcomingVisit: UpcomingVisit(uid: widget.user.uid),
    ),
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex != 4 && _selectedIndex != 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && (_selectedIndex == 4 || _selectedIndex == 1)) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
        appBar: _selectedIndex == 1
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                actions: [
                  TextButton(
                    onPressed: () => setState(
                      () => _selectedIndex = _selectedIndex == 4 ? 0 : 4,
                    ),
                    child: Text(_selectedIndex == 4 ? 'Home' : 'My profile'),
                  ),
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () =>
                        pushScreen(context, const NotificationsScreen()),
                    icon: const MedicoIcon(MedicoGlyph.bell),
                  ),
                ],
                backgroundColor: AppColors.background,
                surfaceTintColor: Colors.transparent,
                title: Image.asset(
                  'assets/images/medico-logo.png',
                  width: 120,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
        body: _selectedIndex == 1
            ? const DoctorSearchScreen()
            : SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: SingleChildScrollView(
                      key: ValueKey(_selectedIndex),
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                      child: _selectedPage(),
                    ),
                  ),
                ),
              ),
        bottomNavigationBar: _selectedIndex == 4
            ? null
            : NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                backgroundColor: AppColors.white,
                indicatorColor: const Color(0xFFDDF3F3),
                destinations: const [
                  NavigationDestination(
                    icon: MedicoIcon(MedicoGlyph.homeMuted),
                    selectedIcon: MedicoIcon(MedicoGlyph.home),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: MedicoIcon(MedicoGlyph.personMuted),
                    selectedIcon: MedicoIcon(MedicoGlyph.person),
                    label: 'Doctors',
                  ),
                  NavigationDestination(
                    icon: MedicoIcon(MedicoGlyph.calendarMuted),
                    selectedIcon: MedicoIcon(MedicoGlyph.calendar),
                    label: 'Visits',
                  ),
                  NavigationDestination(
                    icon: MedicoIcon(MedicoGlyph.fileMuted),
                    selectedIcon: MedicoIcon(MedicoGlyph.file),
                    label: 'Records',
                  ),
                ],
              ),
      ),
    );
  }
}
