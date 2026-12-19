import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor_directory/screens/doctor_search_screen.dart';
import 'package:medico/features/visit_assistant/screens/visit_assistant_screen.dart';

class PatientOverview extends StatelessWidget {
  const PatientOverview({
    super.key,
    required this.firstName,
    required this.upcomingVisit,
  });

  final String firstName;
  final Widget upcomingVisit;
  void _findDoctor(BuildContext context, [String query = '']) {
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
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $firstName',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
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
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How are you feeling today?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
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
                  Expanded(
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
              onPressed: () => _findDoctor(context),
              child: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (label, query, icon) in [
              ('General', 'general', MedicoGlyph.person),
              ('Heart', 'cardio', MedicoGlyph.heart),
              ('Skin', 'dermat', MedicoGlyph.plus),
            ])
              Expanded(
                child: Card(
                  color: Colors.white,
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _findDoctor(context, query),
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
        upcomingVisit,
      ],
    );
  }
}
