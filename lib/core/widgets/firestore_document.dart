import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';

class FirestoreDocument extends StatelessWidget {
  const FirestoreDocument(this.ref, this.view, {super.key});
  final DocumentReference<DocumentData> ref;
  final Widget Function(DocumentData) view;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<DocumentData>>(
        stream: ref.snapshots(),
        builder: (ctx, s) {
          if (s.hasError) return const Text('This information is unavailable.');
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return view(s.data!.data() ?? {});
        },
      );
}
