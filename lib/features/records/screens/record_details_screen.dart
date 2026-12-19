import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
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
    final photo = d['privatePhoto'] == true
        ? record.reference.collection('assets').doc('photo')
        : null;
    final image = d['image'] == true && photo == null
        ? FirebaseStorage.instance.ref(
            'records/${record.reference.parent.parent!.id}/${record.id}',
          )
        : null;
    return ScreenLayout(d['title'], [
      Text(formatVisitTime(context, d['createdAt'])),
      SelectableText(d['notes']),
      if (image != null || photo != null)
        FutureBuilder<Uint8List?>(
          future: photo != null
              ? readPrivatePhoto(photo)
              : image!.getData(8 * 1024 * 1024),
          builder: (_, s) =>
              s.hasError ||
                  (s.connectionState == ConnectionState.done && !s.hasData)
              ? const Text('Attachment unavailable.')
              : s.hasData
              ? InteractiveViewer(
                  child: Image.memory(
                    s.data!,
                    errorBuilder: (_, _, _) =>
                        const Text('Attachment unavailable.'),
                  ),
                )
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
        final batch = db.batch();
        if (photo != null) batch.delete(photo);
        batch.delete(record.reference);
        await batch.commit();
        if (context.mounted) Navigator.pop(context);
      }),
    ]);
  }
}
