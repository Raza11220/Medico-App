import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class CompleteVisitScreen extends StatefulWidget {
  const CompleteVisitScreen(this.id, this.visit, {super.key});
  final String id;
  final DocumentData visit;

  @override
  State<CompleteVisitScreen> createState() => _CompleteVisitScreenState();
}

class _CompleteVisitScreenState extends State<CompleteVisitScreen> {
  String notes = '', rx = '';

  @override
  Widget build(BuildContext context) => ScreenLayout('Complete visit', [
    Text(
      widget.visit['patientName'],
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    Text(formatVisitTime(context, widget.visit['startAt'])),
    buildTextField(
      'Consultation summary',
      (s) => notes = s,
      limit: 4000,
      lines: 5,
    ),
    buildTextField(
      'Prescription, if needed',
      (s) => rx = s,
      limit: 4000,
      lines: 5,
    ),
    AsyncButton('Issue summary and close visit', () async {
      if (notes.isEmpty) throw StateError('Write a summary before closing.');
      if ((widget.visit['startAt'] as Timestamp).toDate().isAfter(
        DateTime.now(),
      )) {
        throw StateError('The appointment has not started.');
      }
      if (!await confirmAction(
        context,
        'Finalize visit?',
        'The patient will receive this summary. The chat will become read-only.',
      )) {
        return;
      }
      final batch = db.batch();
      batch.set(db.collection('prescriptions').doc(widget.id), {
        'patientId': widget.visit['patientId'],
        'doctorId': widget.visit['doctorId'],
        'summary': notes,
        'prescription': rx,
        'createdAt': serverTimestamp,
      });
      batch.update(db.collection('appointments').doc(widget.id), {
        'status': 'completed',
        'updatedAt': serverTimestamp,
      });
      await batch.commit();
      if (context.mounted) Navigator.pop(context);
    }),
  ]);
}
