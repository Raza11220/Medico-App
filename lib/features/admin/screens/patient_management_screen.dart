import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class PatientManagementScreen extends StatefulWidget {
  const PatientManagementScreen({super.key});
  @override
  State<PatientManagementScreen> createState() =>
      _PatientManagementScreenState();
}

class _PatientManagementScreenState extends State<PatientManagementScreen> {
  String search = '';
  late final users = db.collection('users').snapshots();
  @override
  Widget build(BuildContext context) => ScreenLayout('User management', [
    const Text(
      'Suspension blocks access and hides doctor listings. After restoring an account, review and republish its listing separately.',
    ),
    TextField(
      decoration: const InputDecoration(
        labelText: 'Search by name or user ID',
        prefixIcon: Icon(Icons.search),
      ),
      onChanged: (value) => setState(() => search = value.trim().toLowerCase()),
    ),
    StreamBuilder(
      stream: users,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Unable to load accounts.');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final matches = snapshot.data!.docs
            .where((d) => matchesAccount(d.id, d.data()['name'] ?? '', search))
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${matches.length} matching accounts'),
            for (final d in matches) _accountRow(context, d),
          ],
        );
      },
    ),
  ]);
  Widget _accountRow(BuildContext context, FirestoreRow d) {
    final ref = db.collection('suspended').doc(d.id);
    return FirestoreDocument(
      ref,
      key: ValueKey(d.id),
      (status) => ActionTile(
        d.data()['name'] ?? 'Account',
        "${status.isEmpty ? 'Active' : 'Suspended'} - ${d.id}",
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
                    final batch = db.batch()..set(ref, {'at': serverTimestamp});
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
  }
}

bool matchesAccount(String id, String name, String query) => [
  name,
  id,
].any((field) => field.toLowerCase().contains(query.trim().toLowerCase()));
