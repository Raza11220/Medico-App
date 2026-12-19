import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/support/widgets/complaint_screenshot.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = account.uid;
    final complaints = db.collection('complaints');
    return ScreenLayout('Help & complaints', [
      ComplaintForm(
        onSubmit: (fields, attachment) async {
          if (account.uid != uid) {
            throw StateError('Reopen support after signing in.');
          }
          final doc = complaints.doc();
          final batch = db.batch();
          batch.set(doc, {
            ...fields,
            'userId': uid,
            'status': 'Open',
            'createdAt': serverTimestamp,
            if (attachment != null) 'hasScreenshot': true,
          });
          if (attachment != null) {
            batch.set(doc.collection('assets').doc('screenshot'), {
              'bytes': Blob(attachment),
            });
          }
          await batch.commit();
        },
      ),
      Text('My requests', style: Theme.of(context).textTheme.titleLarge),
      FirestoreList(
        complaints.where('userId', isEqualTo: uid),
        'No requests yet.',
        (doc) => Card.outlined(
          child: ExpansionTile(
            title: Text(doc['subject']),
            subtitle: Text(doc['status']),
            children: [
              ListTile(
                title: Text(doc['message']),
                subtitle: Text(doc.data()['reply'] ?? 'Awaiting reply'),
              ),
              if (doc.data()['hasScreenshot'] == true) ComplaintScreenshot(doc),
            ],
          ),
        ),
      ),
    ], keepFieldsMounted: true);
  }
}

class ComplaintForm extends StatefulWidget {
  const ComplaintForm({super.key, required this.onSubmit});
  final Future<void> Function(DocumentData, Uint8List?) onSubmit;
  @override
  State<ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<ComplaintForm> {
  final subject = TextEditingController(), message = TextEditingController();
  String category = 'Appointment';
  Uint8List? attachment;
  bool busy = false;

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = subject.text.trim(), body = message.text.trim();
    if (title.isEmpty || body.isEmpty) {
      throw StateError('Add a subject and message.');
    }
    setState(() => busy = true);
    try {
      await widget.onSubmit({
        'subject': title,
        'message': body,
        'category': category,
      }, attachment);
      if (!mounted) return;
      subject.clear();
      message.clear();
      attachment = null;
      showMessage(context, 'Your request was submitted.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _attach() async {
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await compressPrivatePhoto(file);
      if (mounted) attachment = bytes;
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Choose a readable JPEG or PNG up to 8 MB.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration _field(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    absorbing: busy,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          'How can we help?',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const Card(
          elevation: 0,
          color: Color(0xffdff6f5),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'The clinic administrator can see your message and screenshot. Remove passwords and medical details before sending.',
            ),
          ),
        ),
        const Text('Category'),
        DropdownButtonFormField<String>(
          initialValue: category,
          isExpanded: true,
          decoration: _field('Select a category'),
          items: [
            for (final value in [
              'Appointment',
              'Account',
              'Technical',
              'Other',
            ])
              DropdownMenuItem(value: value, child: Text(value)),
          ],
          onChanged: (v) {
            if (v != null) category = v;
          },
        ),
        const Text('Subject'),
        TextField(
          controller: subject,
          enabled: !busy,
          maxLength: 100,
          decoration: _field('Describe your issue briefly'),
        ),
        const Text('Your message'),
        TextField(
          controller: message,
          enabled: !busy,
          maxLength: 2000,
          maxLines: 4,
          decoration: _field('Tell us what happened...'),
        ),
        if (attachment == null)
          OutlinedButton.icon(
            onPressed: busy ? null : _attach,
            icon: const Icon(Icons.attach_file),
            label: const Text('Attach a screenshot'),
          )
        else ...[
          Image.memory(attachment!, height: 160),
          TextButton(
            onPressed: busy ? null : () => setState(() => attachment = null),
            child: const Text('Remove screenshot'),
          ),
        ],
        AsyncButton('Submit complaint', _submit),
      ],
    ),
  );
}
