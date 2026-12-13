import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class PatientManagementScreen extends StatelessWidget {
  const PatientManagementScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenLayout('Account management', [
    const Text(
      'Suspension blocks access and hides doctor listings. After restoring an account, review and republish its listing separately.',
    ),
    FirestoreList(db.collection('users'), 'No accounts.', (d) {
      final ref = db.collection('suspended').doc(d.id);
      return FirestoreDocument(
        ref,
        (status) => ActionTile(
          d.data()['name'] ?? 'Account',
          status.isEmpty ? 'Active · ${d.id}' : 'Suspended',
          Icons.person_outline,
          d.id == account.uid
              ? null
              : () async {
                  if (!await confirmAction(
                    context,
                    status.isEmpty ? 'Suspend account?' : 'Restore account?',
                    d.data()['name'] ?? d.id,
                  )) {
                    return;
                  }
                  try {
                    if (status.isEmpty) {
                      final listings = await db
                          .collection('doctors')
                          .where('userId', isEqualTo: d.id)
                          .get();
                      final batch = db.batch()
                        ..set(ref, {'at': serverTimestamp});
                      for (final listing in listings.docs) {
                        batch.update(listing.reference, {'isPublished': false});
                      }
                      await batch.commit();
                    } else {
                      await ref.delete();
                    }
                  } catch (_) {
                    if (context.mounted) showMessage(context, 'Update failed.');
                  }
                },
        ),
      );
    }),
  ]);
}
