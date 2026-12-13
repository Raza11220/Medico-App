import 'package:material_ui/material_ui.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class ComplaintsManagementScreen extends StatelessWidget {
  const ComplaintsManagementScreen({super.key});
  @override
  Widget build(BuildContext context) => ScreenLayout('Complaints management', [
    FirestoreList(
      db.collection('complaints'),
      'No support requests.',
      (doc) => _RequestCard(doc, key: ValueKey(doc.id)),
    ),
  ]);
}

class _RequestCard extends StatefulWidget {
  const _RequestCard(this.doc, {super.key});
  final FirestoreRow doc;
  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  late final reply = TextEditingController(
    text: widget.doc.data()['reply'] ?? '',
  );
  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    return Card(
      child: ExpansionTile(
        title: Text(doc['subject']),
        subtitle: Text("${doc['category']} · ${doc['status']}"),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(doc['message']),
          const SizedBox(height: 16),
          if (doc['status'] == 'Resolved')
            SelectableText(doc.data()['reply'] ?? '')
          else ...[
            TextFormField(
              controller: reply,
              maxLines: 4,
              maxLength: 2000,

              decoration: const InputDecoration(labelText: 'Reply to user'),
            ),
            for (final status in ['In progress', 'Resolved'])
              AsyncButton(
                status == 'Resolved' ? 'Reply and resolve' : 'Send update',
                () async {
                  if (reply.text.trim().isEmpty) {
                    throw StateError('Enter a reply.');
                  }
                  await doc.reference.update({
                    'reply': reply.text.trim(),
                    'status': status,
                    'updatedAt': serverTimestamp,
                  });
                },
              ),
          ],
        ],
      ),
    );
  }
}
