import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class DoctorManagementScreen extends StatelessWidget {
  const DoctorManagementScreen({super.key});
  Future<void> decide(FirestoreRow d, bool approve) async {
    final data = d.data();
    final existing = await db
        .collection('doctors')
        .where('userId', isEqualTo: d.id)
        .get();
    if (approve && existing.docs.isNotEmpty) {
      throw StateError(
        'Already linked to a doctor. Review the existing listing.',
      );
    }
    await db.runTransaction((tx) async {
      final ref = db.collection('doctors').doc(d.id);
      final current = await tx.get(d.reference);
      if (current.data()?['status'] != 'pending' ||
          current.data()?['updatedAt'] != data['updatedAt']) {
        throw StateError('Application changed. Review it again.');
      }
      if (approve) {
        if ((await tx.get(ref)).exists) {
          throw StateError('A listing already exists.');
        }
        tx.set(ref, {
          'name': data['name'],
          'userId': d.id,
          'specialty': data['specialty'],
          'qualification': data['qualification'],
          'isPublished': true,
          'currency': 'PKR',
          'consultationFee': 0,
          'createdAt': serverTimestamp,
        });
      }
      tx.update(d.reference, {
        'status': approve ? 'approved' : 'rejected',
        'updatedAt': serverTimestamp,
      });
    });
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Doctor management', [
    const Text(
      'Verify professional credentials with the issuing authority before approving.',
    ),
    FirestoreList(
      db.collection('doctorApplications').where('status', isEqualTo: 'pending'),
      'No applications waiting.',
      (d) {
        final a = d.data();
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  "${a['name']} · ${a['specialty']}\n${a['qualification']}\nRegistration ${a['registration']}",
                ),
                AsyncButton('Approve and publish', () async {
                  if (await confirmAction(
                    context,
                    'Publish doctor?',
                    'Confirm that you verified these credentials.',
                  )) {
                    await decide(d, true);
                  }
                }),
                AsyncButton('Reject application', () async {
                  if (await confirmAction(
                    context,
                    'Reject application?',
                    'They may submit again.',
                  )) {
                    await decide(d, false);
                  }
                }),
              ],
            ),
          ),
        );
      },
      sort: 'updatedAt',
    ),
    const Divider(),
    FirestoreList(db.collection('doctors'), 'No listings.', (d) {
      final published = d.data()['isPublished'] == true;
      return SwitchListTile(
        value: published,
        title: Text(d.data()['name'] ?? d.id),
        subtitle: Text(published ? 'Published' : 'Hidden'),
        onChanged: (v) async {
          try {
            await d.reference.update({'isPublished': v});
          } catch (_) {
            if (context.mounted) {
              showMessage(context, 'Unable to change visibility.');
            }
          }
        },
      );
    }),
  ]);
}
