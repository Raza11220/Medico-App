import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class RecordDetailsScreen extends StatelessWidget {
  const RecordDetailsScreen(this.record, {super.key});
  final FirestoreRow record;

  @override
  Widget build(BuildContext context) {
    final d = record.data();
    final image = d['image'] == true
        ? FirebaseStorage.instance.ref('records/${account.uid}/${record.id}')
        : null;
    return ScreenLayout(d['title'], [
      Text(formatVisitTime(context, d['createdAt'])),
      SelectableText(d['notes']),
      if (image != null)
        FutureBuilder<Uint8List?>(
          future: image.getData(8 * 1024 * 1024),
          builder: (_, s) => s.hasError
              ? const Text('Attachment unavailable.')
              : s.hasData
              ? InteractiveViewer(child: Image.memory(s.data!))
              : const Center(child: CircularProgressIndicator()),
        ),
      AsyncButton('Delete record', () async {
        if (!await confirmAction(
          context,
          'Delete this record?',
          'This also removes its attachment.',
        )) {
          return;
        }
        try {
          await image?.delete();
        } on FirebaseException catch (e) {
          if (e.code != 'object-not-found') rethrow;
        }
        await record.reference.delete();
        if (context.mounted) Navigator.pop(context);
      }),
    ]);
  }
}
