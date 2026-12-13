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
  bool _pendingOnly = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Doctor dashboard'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () =>
                pushScreen(context, DoctorSettingsScreen(widget.doctorId)),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'My availability',
            icon: const MedicoIcon(MedicoGlyph.calendarMuted),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DoctorAvailabilityScreen(doctorId: widget.doctorId),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctorName,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Manage your consultation requests.\n'
                        'Times use your device timezone.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      if (widget.isDemo) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Demo account · No real consultations',
                          style: TextStyle(color: AppColors.teal),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        children: [
                          ChoiceChip(
                            label: const Text('Pending'),
                            selected: _pendingOnly,
                            onSelected: (_) {
                              setState(() => _pendingOnly = true);
                            },
                          ),
                          ChoiceChip(
                            label: const Text('All appointments'),
                            selected: !_pendingOnly,
                            onSelected: (_) {
                              setState(() => _pendingOnly = false);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AppointmentRequestsScreen(
                    doctorId: widget.doctorId,
                    pending: _pendingOnly,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
