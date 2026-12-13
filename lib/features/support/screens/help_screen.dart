import 'package:material_ui/material_ui.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final subject = TextEditingController(), message = TextEditingController();
  String category = 'Appointment';
  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Help & complaints', [
    Text('How can we help?', style: Theme.of(context).textTheme.headlineSmall),
    const Text(
      'Send a support request to the clinic administrator. Leave out medical details and passwords.',
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final label in ['Appointment', 'Account', 'Technical', 'Other'])
          ChoiceChip(
            label: Text(label),
            selected: category == label,
            onSelected: (_) => setState(() => category = label),
          ),
      ],
    ),
    TextField(
      controller: subject,
      maxLength: 100,
      decoration: const InputDecoration(labelText: 'Subject'),
    ),
    TextField(
      controller: message,
      maxLength: 2000,
      maxLines: 4,
      decoration: const InputDecoration(labelText: 'Your message'),
    ),
    AsyncButton('Submit request', () async {
      final title = subject.text.trim(), body = message.text.trim();
      if (title.isEmpty || body.isEmpty) {
        throw StateError('Add a subject and message.');
      }
      await db.collection('complaints').add({
        'userId': account.uid,
        'subject': title,
        'message': body,
        'category': category,
        'status': 'Open',
        'createdAt': serverTimestamp,
      });
      if (!context.mounted) return;
      if (subject.text.trim() == title) subject.clear();
      if (message.text.trim() == body) message.clear();
      showMessage(context, 'Your request was submitted.');
    }),
    Text('My requests', style: Theme.of(context).textTheme.titleLarge),
    FirestoreList(
      db.collection('complaints').where('userId', isEqualTo: account.uid),
      'No requests yet.',
      (doc) => Card(
        child: ExpansionTile(
          title: Text(doc['subject']),
          subtitle: Text(doc['status']),
          children: [
            ListTile(
              title: Text(doc['message']),
              subtitle: Text(doc.data()['reply'] ?? 'Awaiting reply'),
            ),
          ],
        ),
      ),
    ),
  ]);
}
