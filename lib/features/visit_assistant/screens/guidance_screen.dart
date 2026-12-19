import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';

class GuidanceScreen extends StatelessWidget {
  const GuidanceScreen(
    this.result, {
    this.local = false,
    this.symptoms = const [],
    this.duration,
    super.key,
  });
  final String result;
  final bool local;
  final List<String> symptoms;
  final String? duration;

  @override
  Widget build(BuildContext context) => ScreenLayout('Your guidance', [
    const Center(
      child: CircleAvatar(
        radius: 44,
        backgroundColor: Color(0xffddf6f6),
        child: MedicoIcon(MedicoGlyph.shield, size: 44),
      ),
    ),
    Text(
      'A doctor can help you decide.',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text(
      'Use these questions to plan your next visit.',
      style: TextStyle(color: AppColors.textSecondary),
    ),
    Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const MedicoIcon(MedicoGlyph.person),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Questions for your doctor',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SelectableText(result, style: const TextStyle(height: 1.55)),
          ],
        ),
      ),
    ),
    if (symptoms.isNotEmpty || duration != null) ...[
      const Text(
        'Your symptoms',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      Text(
        [...symptoms, ?duration].join('  \u2022  '),
        style: TextStyle(color: Theme.of(context).colorScheme.primary),
      ),
    ],
    Container(
      decoration: BoxDecoration(
        color: const Color(0xffe5f1fb),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(16),
      child: Text(
        local
            ? 'Local AI selected these questions. It cannot diagnose conditions or assess emergencies.'
            : 'AI suggestions can be inaccurate. Only a clinician can assess your symptoms.',
      ),
    ),
    FilledButton(
      onPressed: () => pushScreen(context, const DoctorSearchScreen()),
      child: const Text('Find a doctor'),
    ),
    TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Edit symptoms'),
    ),
  ]);
}
