import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/core/widgets/firestore_document.dart';

import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ConsultationSummaryScreen extends StatelessWidget {
  const ConsultationSummaryScreen(this.data, {super.key}) : draft = false;
  const ConsultationSummaryScreen.draft(this.data, {super.key}) : draft = true;
  final bool draft;
  final DocumentData data;

  @override
  Widget build(BuildContext context) {
    final prescription = (data['prescription'] as String?)?.trim() ?? '';
    final hasRx = prescription.isNotEmpty;
    final sections = {
      'Clinical notes': data['summary'] as String,
      'Prescription': hasRx ? prescription : 'None issued',
    };
    final header = [
      if (draft) ...[
        'Medico | DRAFT - NOT ISSUED',
        "Scheduled for ${formatVisitTime(context, data['startAt'])}",
        'For review only. Not a valid prescription.',
        'This draft is not in the patient record.',
      ] else ...[
        'Medico | Consultation summary',
        formatVisitTime(context, data['createdAt']),
        "Doctor ID  ${data['doctorId']}",
        "Patient ID  ${data['patientId']}",
      ],
    ];
    final lines = [
      ...header,
      for (final section in sections.entries) ...[section.key, section.value],
    ];
    return ScreenLayout(
      draft
          ? 'Draft preview'
          : hasRx
          ? 'E-prescription'
          : 'Consultation summary',
      [
        if (!draft)
          Card(
            elevation: 0,
            color: const Color(0xffe3f5ff),
            child: ListTile(
              leading: const MedicoIcon(MedicoGlyph.file),
              title: const Text('Your care, documented'),
              subtitle: Text(header[1]),
            ),
          ),
        Card.outlined(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (draft) ...[
                  Text(
                    header.first,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                  for (final line in header.skip(1)) Text(line),
                ] else ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      'assets/images/medico-logo.png',
                      width: 112,
                      height: 36,
                      fit: BoxFit.contain,
                    ),
                  ),
                  Text(
                    hasRx ? 'PRESCRIPTION PREVIEW' : 'CONSULTATION SUMMARY',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const Divider(),
                  if (data['doctorId'] is String)
                    FirestoreDocument(
                      db.collection('doctors').doc(data['doctorId']),
                      (d) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: DoctorAvatar(
                          demo: d['isDemo'] == true,
                          photo: DoctorPhoto.prescription,
                        ),
                        title: Text(d['name'] ?? 'Doctor'),
                        subtitle: Text(d['specialty'] ?? ''),
                      ),
                    ),
                  if (data['patientId'] != null) ...[
                    const Text(
                      'Patient ID',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SelectableText(data['patientId'].toString()),
                  ],
                ],
                for (final section in sections.entries)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xfff4f8ff),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.key,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        SelectableText(section.value),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!draft)
          const Card(
            elevation: 0,
            color: Color(0xffe2f6f5),
            child: ListTile(
              leading: MedicoIcon(MedicoGlyph.shield),
              title: Text('Saved in patient health records'),
            ),
          ),
        AsyncButton('Print or save PDF', () async {
          final pdf = pw.Document();
          pdf.addPage(
            pw.MultiPage(
              header: draft ? (_) => pw.Text('DRAFT - NOT ISSUED') : null,
              build: (_) => [
                for (final line in lines) pw.Paragraph(text: line),
              ],
            ),
          );
          await Printing.layoutPdf(
            name: draft ? 'Medico-draft.pdf' : 'Medico-visit.pdf',
            onLayout: (_) async => pdf.save(),
          );
        }),
      ],
      keepFieldsMounted: true,
    );
  }
}
