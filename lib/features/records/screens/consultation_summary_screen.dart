import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/firestore_document.dart';

import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ConsultationSummaryScreen extends StatelessWidget {
  const ConsultationSummaryScreen(this.data, {super.key});
  final DocumentData data;

  @override
  Widget build(BuildContext context) {
    final date = formatVisitTime(context, data['createdAt']);
    final lines = [
      'Medico | Consultation summary',
      date,
      "Doctor ID  ${data['doctorId']}",
      "Patient ID  ${data['patientId']}",
      'Clinical notes',
      data['summary'] as String,
      'Prescription',
      data['prescription'] == ''
          ? 'None issued'
          : data['prescription'] as String,
    ];
    return ScreenLayout('Consultation summary', [
      if (data['doctorId'] is String)
        FirestoreDocument(
          db.collection('doctors').doc(data['doctorId']),
          (d) => ListTile(
            leading: DoctorAvatar(
              demo: d['isDemo'] == true,
              photo: DoctorPhoto.prescription,
            ),
            title: Text(d['name'] ?? 'Doctor'),
            subtitle: Text(d['specialty'] ?? ''),
          ),
        ),
      for (final (i, line) in lines.indexed)
        SelectableText(
          line,
          style: [0, 4, 6].contains(i)
              ? Theme.of(context).textTheme.titleLarge
              : null,
        ),
      AsyncButton('Print or save PDF', () async {
        final pdf = pw.Document();
        pdf.addPage(
          pw.MultiPage(
            build: (_) => [for (final line in lines) pw.Paragraph(text: line)],
          ),
        );
        await Printing.layoutPdf(
          name: 'Medico-visit.pdf',
          onLayout: (_) async => pdf.save(),
        );
      }),
    ]);
  }
}
