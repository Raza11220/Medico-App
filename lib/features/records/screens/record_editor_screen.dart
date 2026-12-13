import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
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
    if (photo != null)
      ActionTile(
        photo!.name,
        'Tap to remove attachment',
        Icons.image_outlined,
        () => setState(() => photo = null),
      ),
    for (final source in ImageSource.values)
      AsyncButton(
        source == ImageSource.camera
            ? 'Photograph report'
            : 'Select report image',
        () async {
          final picked = await ImagePicker().pickImage(
            source: source,
            maxWidth: 2000,
            imageQuality: 88,
          );
          if (mounted && picked != null) setState(() => photo = picked);
        },
      ),
    AsyncButton('Save record', () async {
      if (title.isEmpty) throw StateError('Enter a title.');
      final ref = personal.collection('records').doc();
      final file = photo;
      Reference? uploaded;
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (bytes.length >= 8 * 1024 * 1024) {
          throw StateError('Select an image smaller than 8 MB.');
        }
        final path = FirebaseStorage.instance.ref(
          'records/${account.uid}/${ref.id}',
        );
        final png = bytes.isNotEmpty && bytes.first == 137;
        if (!png && (bytes.isEmpty || bytes.first != 255)) {
          throw StateError('Use PNG or JPEG.');
        }
        await path.putData(
          bytes,
          SettableMetadata(contentType: png ? 'image/png' : 'image/jpeg'),
        );
        uploaded = path;
      }
      try {
        await ref.set({
          'title': title,
          'notes': notes,
          'createdAt': serverTimestamp,
          'image': file != null,
        });
      } catch (_) {
        await uploaded?.delete();
        rethrow;
      }
      if (context.mounted) Navigator.pop(context);
    }),
  ]);
}
