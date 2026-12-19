import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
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
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 552),
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChooseDateScreen(
                      doctorId: doctorId,
                      doctorName: doctorText(data, 'name'),
                      isDemo: data['isDemo'] == true,
                      specialty: doctorText(data, 'specialty', ''),
                      fee: doctorFee(data),
                    ),
                  ),
                );
              },
              child: const Text('View available slots'),
            ),
          ),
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
                Center(
                  child: DoctorAvatar(
                    demo: data['isDemo'] == true,
                    photo: DoctorPhoto.profile,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  doctorText(data, 'name'),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  doctorText(data, 'specialty'),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
                if (data['isDemo'] == true)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Demo profile. For testing only.'),
                  ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, box) {
                    final width = box.maxWidth < 300
                        ? box.maxWidth
                        : (box.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        for (final fact in [
                          (
                            'Experience',
                            experience == null
                                ? 'Not provided'
                                : '${experience.toStringAsFixed(0)} years',
                          ),
                          ('Qualification', doctorText(data, 'qualification')),
                        ])
                          Container(
                            width: width,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fact.$2,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  fact.$1,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                const Text(
                  'About',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  doctorText(data, 'about', 'No introduction provided yet.'),
                  style: const TextStyle(
                    height: 1.55,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xffe1f4f8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const MedicoIcon(MedicoGlyph.video),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Video consultation  \u2022  ${doctorFee(data)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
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
