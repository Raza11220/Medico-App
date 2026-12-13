import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';

class BookingCompleteScreen extends StatelessWidget {
  const BookingCompleteScreen(this.id, this.isDemo, {super.key});
  final String id;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.teal,
            child: MedicoIcon(MedicoGlyph.checkWhite, size: 44),
          ),
          const SizedBox(height: 24),
          const Text(
            'Request received',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            isDemo
                ? 'Your demo booking has been saved. '
                      'No real consultation is scheduled.'
                : 'Your slot is reserved while you wait '
                      'for the doctor to accept your request.',
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.6),
          ),
          const SizedBox(height: 20),
          SelectableText('Reference: $id', textAlign: TextAlign.center),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Return home'),
          ),
        ],
      ),
    );
  }
}
