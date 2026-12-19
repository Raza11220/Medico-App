import 'package:material_ui/material_ui.dart';

import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/visit_assistant/screens/guidance_screen.dart';
import 'package:medico/features/visit_assistant/screens/skin_photo_screen.dart';
import 'package:medico/features/visit_assistant/services/visit_request.dart';

class VisitAssistantScreen extends StatefulWidget {
  const VisitAssistantScreen({super.key});

  @override
  State<VisitAssistantScreen> createState() => _VisitAssistantScreenState();
}

class _VisitAssistantScreenState extends State<VisitAssistantScreen> {
  String description = '';
  final symptoms = <String>{};
  String? duration;
  String get notes => [
    if (description.isNotEmpty) description,
    if (symptoms.isNotEmpty) 'Symptoms: ${symptoms.join(', ')}',
    if (duration != null) 'Duration: $duration',
  ].join('\n');

  void _edit(VoidCallback update) => setState(() {
    update();
    consent = false;
  });

  InputDecoration _field(String hint, {Widget? icon}) => InputDecoration(
    hintText: hint,
    prefixIcon: icon,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );
  bool consent = false;

  @override
  Widget build(BuildContext context) => ScreenLayout('Symptom checker', [
    Image.asset(
      'assets/images/medical-kit-3d.png',
      height: 106,
      excludeFromSemantics: true,
    ),
    Text(
      'What’s bothering you?',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text(
      'Describe how you feel to prepare questions for your doctor. AI can make mistakes and cannot diagnose conditions or assess emergencies.',
      style: TextStyle(color: AppColors.textSecondary),
    ),
    TextFormField(
      initialValue: description,
      decoration: _field('Describe your symptoms…'),
      onChanged: (s) => _edit(() => description = s.trim()),
      maxLines: 4,
      maxLength: 2000,
    ),
    const Text(
      'Symptoms (optional)',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final s in ['Headache', 'Cough', 'Fever', 'Fatigue'])
          FilterChip(
            label: Text(s),
            selected: symptoms.contains(s),
            selectedColor: const Color(0xffddf6f6),
            backgroundColor: Colors.white,
            onSelected: (selected) => _edit(() {
              if (selected) {
                symptoms.add(s);
              } else {
                symptoms.remove(s);
              }
            }),
          ),
      ],
    ),
    const Text(
      'How long have you felt this way?',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    DropdownButtonFormField<String>(
      initialValue: duration,
      isExpanded: true,
      decoration: _field(
        'Choose duration',
        icon: const MedicoIcon(MedicoGlyph.clock, size: 20),
      ),
      items: [
        for (final label in [
          'Less than a day',
          'A few days',
          'One to four weeks',
          'Over four weeks',
          'Not sure',
        ])
          DropdownMenuItem(value: label, child: Text(label)),
      ],
      onChanged: (value) => _edit(() => duration = value),
    ),
    TextButton.icon(
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text('Check a skin photo'),
      onPressed: () {
        setState(() => consent = false);
        pushScreen(context, SkinPhotoScreen(notes: notes));
      },
    ),
    Text(
      useLocalAssistant
          ? 'Use fictional notes only. Your text goes to Ollama on your computer.'
          : 'Exclude identifying details. Your text will be sent to OpenAI through Medico.',
    ),
    CheckboxListTile(
      value: consent,
      title: const Text('I agree to send this information for AI processing.'),
      onChanged: (v) => setState(() => consent = v == true),
    ),
    AsyncButton('Prepare questions', () async {
      if ((description.isEmpty && symptoms.isEmpty) || !consent) {
        throw StateError('Describe or select a symptom and confirm consent.');
      }
      final input = notes;
      final result = await requestVisitGuidance(
        input,
        stillConsented: () => mounted && consent && input == notes,
      );
      if (context.mounted && result != null) {
        pushScreen(
          context,
          GuidanceScreen(
            result.questions,
            local: useLocalAssistant,
            symptoms: symptoms.toList(),
            duration: duration,
          ),
        );
      }
    }),
  ], keepFieldsMounted: true);
}
