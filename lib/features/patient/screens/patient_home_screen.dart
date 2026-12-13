import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/patient/screens/my_appointments_screen.dart';
import 'package:medico/features/patient/screens/patient_profile_screen.dart';
import 'package:medico/features/records/screens/medical_records_screen.dart';
import 'package:medico/features/visit_assistant/screens/visit_assistant_screen.dart';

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
    return name.isEmpty ? 'Patient' : name;
  }

  void _findDoctor() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const DoctorSearchScreen()));
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }

  Widget _home() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hello,',
          style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          _name,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE1F5F4), Color(0xFFEDF2FF)],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your care,\nin one place.',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'A simpler way to manage your health journey.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Image.asset(
                  'assets/images/medical-kit-3d.png',
                  height: 150,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _navigationCard(
          icon: Icons.person_search_outlined,
          title: 'Find a doctor',
          subtitle: 'Search specialties and consultation fees',
          onTap: _findDoctor,
        ),
        const SizedBox(height: 24),
        _sectionTitle('Your health space'),
        const SizedBox(height: 12),
        _navigationCard(
          icon: Icons.auto_awesome_outlined,
          title: 'Prepare for a visit',
          subtitle: 'Organize symptoms and photos with AI',
          onTap: () => pushScreen(context, const VisitAssistantScreen()),
        ),
        const SizedBox(height: 14),
        _navigationCard(
          icon: Icons.calendar_month_outlined,
          title: 'My appointments',
          subtitle: 'Keep track of your consultations',
          onTap: () => setState(() => _selectedIndex = 1),
        ),
        const SizedBox(height: 12),
        _navigationCard(
          icon: Icons.folder_outlined,
          title: 'Health records',
          subtitle: 'Prescriptions and reports together',
          onTap: () => setState(() => _selectedIndex = 2),
        ),
      ],
    );
  }

  Widget _navigationCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Icon(icon, color: AppColors.teal, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _selectedPage() => switch (_selectedIndex) {
    1 => MyAppointmentsScreen(user: widget.user),
    2 => const MedicalRecordsScreen(),
    3 => const PatientProfileScreen(),
    _ => _home(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => pushScreen(context, const NotificationsScreen()),
            icon: const Icon(Icons.notifications_outlined),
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
      body: SafeArea(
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        backgroundColor: AppColors.white,
        indicatorColor: const Color(0xFFDDF3F3),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Visits',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Records',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
