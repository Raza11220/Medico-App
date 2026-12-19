import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';

class FirestoreList extends StatelessWidget {
  const FirestoreList(
    this.query,
    this.empty,
    this.tile, {
    super.key,
    this.sort = 'createdAt',
    this.header,
    this.include,
  });
  final Query<DocumentData> query;
  final bool Function(FirestoreRow)? include;
  final String empty, sort;
  final Widget Function(FirestoreRow) tile;
  final Widget Function(List<FirestoreRow>)? header;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<DocumentData>>(
        stream: query.snapshots(),
        builder: (context, s) {
          if (s.hasError) {
            return const Text(
              'Unable to load data. Check your access or connection.',
            );
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = s.data!.docs
              .where((doc) => include?.call(doc) ?? true)
              .toList();
          int date(FirestoreRow d) => d.data()[sort] is Timestamp
              ? (d.data()[sort] as Timestamp).millisecondsSinceEpoch
              : 0;
          docs.sort((a, b) => date(b).compareTo(date(a)));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!(docs),
              if (docs.isEmpty) Text(empty),
              for (final d in docs)
                KeyedSubtree(key: ValueKey(d.id), child: tile(d)),
            ],
          );
        },
      );
}
