import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/widgets/async_button.dart';

class ProfilePhoto extends StatefulWidget {
  const ProfilePhoto({super.key});

  @override
  State<ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends State<ProfilePhoto> {
  late final ref = FirebaseStorage.instance.ref('avatars/${account.uid}');
  late Future<Uint8List?> photo = ref.getData(2 * 1024 * 1024);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: photo,
    builder: (_, s) => Column(
      children: [
        CircleAvatar(
          radius: 42,
          backgroundImage: s.data == null ? null : MemoryImage(s.data!),
          child: s.data == null
              ? const Icon(Icons.person_outline, size: 40)
              : null,
        ),
        Wrap(
          spacing: 8,
          children: [
            AsyncButton('Change private photo', () async {
              final file = await ImagePicker().pickImage(
                source: ImageSource.gallery,
                maxWidth: 640,
                imageQuality: 78,
              );
              if (file == null) return;
              final bytes = await file.readAsBytes();
              if (bytes.length >= 2097152 ||
                  bytes.isEmpty ||
                  ![137, 255].contains(bytes.first)) {
                throw StateError('Use a JPEG or PNG under 2 MB.');
              }
              await ref.putData(
                bytes,
                SettableMetadata(
                  contentType: bytes.first == 137 ? 'image/png' : 'image/jpeg',
                ),
              );
              if (mounted) setState(() => photo = Future.value(bytes));
            }),
            if (s.hasData)
              AsyncButton('Remove', () async {
                await ref.delete();
                if (mounted) setState(() => photo = Future.value(null));
              }),
          ],
        ),
      ],
    ),
  );
}
