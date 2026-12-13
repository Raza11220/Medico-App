import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/features/appointments/screens/choose_date_screen.dart';
import 'package:medico/features/doctor_directory/utils/doctor_fields.dart';

class DoctorProfileScreen extends StatelessWidget {
  const DoctorProfileScreen({
    super.key,
    required this.doctorId,
    required this.data,
  });

  final String doctorId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final experience = doctorNumber(data, 'experienceYears');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor profile'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChooseDateScreen(
                  doctorId: doctorId,
                  doctorName: doctorText(data, 'name'),
                  isDemo: data['isDemo'] == true,
                ),
              ),
            );
          },
          child: const Text('View available slots'),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 44,
                        backgroundColor: Color(0xFFE1F5F4),
                        child: Icon(
                          Icons.medical_services_outlined,
                          size: 40,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        doctorText(data, 'name'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        doctorText(data, 'specialty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.teal,
                        ),
                      ),
                      if (data['isDemo'] == true) ...[
                        const SizedBox(height: 16),
                        const Chip(label: Text('Demo profile')),
                        const Text(
                          'Fictional profile for app testing.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Qualification'),
                  subtitle: Text(doctorText(data, 'qualification')),
                ),
                ListTile(
                  leading: const Icon(Icons.work_outline),
                  title: const Text('Experience'),
                  subtitle: Text(
                    experience == null
                        ? 'Not provided'
                        : '${experience.toStringAsFixed(0)} years',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Consultation fee'),
                  subtitle: Text(doctorFee(data)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'About',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  doctorText(data, 'about', 'No introduction provided yet.'),
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: AppColors.textSecondary,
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
