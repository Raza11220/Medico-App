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

  void _findDoctor([String query = '']) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DoctorSearchScreen(initialQuery: query),
      ),
    );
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
        Text('Hello, $_name', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        const Text(
          'Here’s your health overview for today.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How are you feeling today?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Prepare questions for your doctor.',
                          style: TextStyle(color: Color(0xffB8EAF0)),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Image.asset(
                      'assets/images/medical-kit-3d.png',
                      height: 115,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    pushScreen(context, const VisitAssistantScreen()),
                child: const Text('Check symptoms'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _sectionTitle('Browse by specialty')),
            TextButton(
              onPressed: () => _findDoctor(),
              child: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (label, query, icon) in [
              ('General', 'general', MedicoGlyph.plus),
              ('Heart', 'cardio', MedicoGlyph.heart),
              ('Skin', 'dermat', MedicoGlyph.shield),
            ])
              Expanded(
                child: Card(
                  color: Colors.white,
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _findDoctor(query),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          MedicoIcon(icon),
                          const SizedBox(height: 8),
                          Text(label, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _sectionTitle('Your upcoming appointment'),
        const SizedBox(height: 12),
        UpcomingVisit(uid: widget.user.uid),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => _findDoctor(),
          icon: const MedicoIcon(MedicoGlyph.search),
          label: const Text('Find a doctor'),
        ),
      ],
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
            icon: MedicoIcon(MedicoGlyph.homeMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.home),
            label: 'Home',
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
          NavigationDestination(
            icon: MedicoIcon(MedicoGlyph.personMuted),
            selectedIcon: MedicoIcon(MedicoGlyph.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
