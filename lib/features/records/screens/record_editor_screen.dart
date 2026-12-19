import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class RecordEditorScreen extends StatefulWidget {
  const RecordEditorScreen({super.key});

  @override
  State<RecordEditorScreen> createState() => _RecordEditorScreenState();
}

class _RecordEditorScreenState extends State<RecordEditorScreen> {
  String title = '', notes = '';
  XFile? photo;

  @override
  Widget build(BuildContext context) => ScreenLayout('Private record', [
    buildTextField('Title', (v) => title = v),
    buildTextField('Notes', (v) => notes = v, lines: 5, limit: 5000),
    const Text(
      'A compressed copy is saved privately. Keep the original report.',
    ),
    if (photo != null)
      ActionTile(
        photo!.name,
        'Tap to remove attachment',
        Icons.image_outlined,
        () => setState(() => photo = null),
      ),
    for (final source in ImageSource.values)
      if (!isWindowsDesktop || source != ImageSource.camera)
        AsyncButton(
          source == ImageSource.camera
              ? 'Photograph report'
              : 'Select report image',
          () async {
            final picked = await ImagePicker().pickImage(
              source: source,
              maxWidth: 2000,
              maxHeight: 2000,
              requestFullMetadata: false,
              imageQuality: 88,
            );
            if (mounted && picked != null) setState(() => photo = picked);
          },
        ),
    AsyncButton('Save record', () async {
      if (title.isEmpty) throw StateError('Enter a title.');
      final ref = personal.collection('records').doc();
      final file = photo;
      final batch = db.batch();
      final fields = <String, dynamic>{
        'title': title,
        'notes': notes,
        'createdAt': serverTimestamp,
        'image': file != null,
        if (file != null) 'privatePhoto': true,
      };
      if (file != null) {
        final bytes = await compressPrivatePhoto(file);
        batch.set(ref.collection('assets').doc('photo'), {
          'bytes': Blob(bytes),
        });
      }
      batch.set(ref, fields);
      await batch.commit();
      if (context.mounted) Navigator.pop(context);
    }),
  ]);
}
