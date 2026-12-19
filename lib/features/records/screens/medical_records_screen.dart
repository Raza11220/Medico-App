import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/section_filters.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';
import 'package:medico/features/records/screens/record_details_screen.dart';
import 'package:medico/features/records/screens/record_editor_screen.dart';

enum RecordFilter { all, prescriptions, reports }

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({super.key});
  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  RecordFilter filter = RecordFilter.all;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Your health records',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFE1F4FA),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your care, in one place',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Keep your reports and prescriptions ready for your next consultation.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      SectionFilters(
        options: const {
          RecordFilter.all: 'All',
          RecordFilter.prescriptions: 'Prescriptions',
          RecordFilter.reports: 'Reports',
        },
        selected: filter,
        onChanged: (v) => setState(() => filter = v),
      ),
      const SizedBox(height: 12),
      if (filter != RecordFilter.reports)
        FirestoreList(
          db
              .collection('prescriptions')
              .where('patientId', isEqualTo: account.uid),
          filter == RecordFilter.all
              ? 'No consultations on file.'
              : 'No prescriptions yet.',
          (d) => RecordCard(
            title: hasPrescription(d.data())
                ? 'Prescription and summary'
                : 'Consultation summary',
            date: formatVisitTime(context, d.data()['createdAt']),
            open: () =>
                pushScreen(context, ConsultationSummaryScreen(d.data())),
          ),
          include: filter == RecordFilter.prescriptions
              ? (d) => hasPrescription(d.data())
              : null,
        ),
      if (filter != RecordFilter.prescriptions) ...[
        const SizedBox(height: 12),
        FirestoreList(
          personal.collection('records'),
          'No personal records yet.',
          (d) => RecordCard(
            title: d.data()['title'],
            date: formatVisitTime(context, d.data()['createdAt']),
            open: () => pushScreen(context, RecordDetailsScreen(d)),
          ),
        ),
      ],
      const SizedBox(height: 16),
      OutlinedButton.icon(
        icon: const MedicoIcon(MedicoGlyph.plus),
        onPressed: () => pushScreen(context, const RecordEditorScreen()),
        label: const Text('Add report or note'),
      ),
    ],
  );
}

bool hasPrescription(Map<String, dynamic> data) {
  final value = data['prescription'];
  return value is String && value.trim().isNotEmpty;
}

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    required this.date,
    required this.open,
  });
  final String title, date;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: const MedicoIcon(MedicoGlyph.file),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(date, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(
            'View document',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      onTap: open,
    ),
  );
}
