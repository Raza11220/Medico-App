import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/records/screens/consultation_summary_screen.dart';

class CompleteVisitScreen extends StatefulWidget {
  const CompleteVisitScreen(this.id, this.visit, {super.key});
  final String id;
  final DocumentData visit;

  @override
  State<CompleteVisitScreen> createState() => _CompleteVisitScreenState();
}

class _CompleteVisitScreenState extends State<CompleteVisitScreen>
    with WidgetsBindingObserver {
  static const _issueLabel = 'Issue summary and close visit';
  String notes = '';
  final _instructions = TextEditingController();
  String get rx => _instructions.text.trim();

  Future<void> _addMedicine() async {
    String medicine = '', dose = '';
    final entry = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (_, update) => AlertDialog(
          title: const Text('Add medicine'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              buildTextField(
                'Medicine name',
                (v) => update(() => medicine = v),
                limit: 150,
              ),
              buildTextField(
                'Dose / frequency / duration',
                (v) => update(() => dose = v),
                limit: 500,
                lines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: medicine.isEmpty || dose.isEmpty
                  ? null
                  : () => Navigator.pop(dialog, '$medicine - $dose'),
              child: const Text('Insert medicine'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || entry == null) return;
    final combined = [if (rx.isNotEmpty) rx, entry].join('\n');
    if (combined.length > 4000) {
      showMessage(
        context,
        'Prescription exceeds 4,000 characters. Shorten the text first.',
      );
      return;
    }
    _instructions.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );
  }

  Timer? _unlock;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleUnlock();
  }

  void _scheduleUnlock() {
    _unlock?.cancel();
    final start = widget.visit['startAt'];
    _started = false;
    if (start is! Timestamp) return;
    final remaining = start.toDate().difference(DateTime.now());
    _started = remaining <= Duration.zero;
    if (!_started) {
      _unlock = Timer(remaining, () => setState(() => _started = true));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_scheduleUnlock);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unlock?.cancel();
    _instructions.dispose();
    super.dispose();
  }

  void _preview() {
    if (notes.isEmpty) {
      showMessage(context, 'Write a summary to preview it.');
      return;
    }
    FocusScope.of(context).unfocus();
    pushScreen(
      context,
      ConsultationSummaryScreen.draft({
        'startAt': widget.visit['startAt'],
        'summary': notes,
        'prescription': rx,
      }),
    );
  }

  Future<void> _showStartTime() async {
    final start = formatVisitTime(context, widget.visit['startAt']);
    final preview = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Visit scheduled for later'),
        content: Text(
          'You can issue the summary at $start (local time). '
          'To meet sooner, the patient can request an earlier slot from Visit details. '
          'You will need to accept the new request.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Back to notes'),
          ),
          if (notes.isNotEmpty)
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Preview draft'),
            ),
        ],
      ),
    );
    if (mounted && preview == true) _preview();
  }

  @override
  Widget build(BuildContext context) => ScreenLayout(
    'Write e-prescription',
    [
      Text(
        widget.visit['patientName'],
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      Text(
        "Scheduled start (local time)\n${formatVisitTime(context, widget.visit['startAt'])}",
      ),
      buildTextField(
        'Clinical assessment and follow-up',
        (s) => notes = s,
        initial: notes,
        limit: 4000,
        lines: 5,
      ),
      TextFormField(
        controller: _instructions,
        maxLength: 4000,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Prescription, if needed',
          border: OutlineInputBorder(),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _addMedicine,
          icon: const Icon(Icons.add),
          label: const Text('Add medicine'),
        ),
      ),
      if (widget.visit['startAt'] is! Timestamp)
        const Text('Start time unavailable. Reopen the visit to refresh it.')
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: _preview,
              child: const Text('Preview draft'),
            ),
            if (!_started) ...[
              const SizedBox(height: 12),
              Text(
                "Issuing unlocks at ${formatVisitTime(context, widget.visit['startAt'])} (local time). A preview stays out of the patient's records.",
              ),
            ],
          ],
        ),
    ],
    footer: widget.visit['startAt'] is! Timestamp
        ? const FilledButton(onPressed: null, child: Text(_issueLabel))
        : AsyncButton(_issueLabel, () async {
            FocusScope.of(context).unfocus();
            if (!_started &&
                (widget.visit['startAt'] as Timestamp).toDate().isAfter(
                  DateTime.now(),
                )) {
              await _showStartTime();
              return;
            }
            if (notes.isEmpty) {
              throw StateError('Write a summary before closing.');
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
  );
}
