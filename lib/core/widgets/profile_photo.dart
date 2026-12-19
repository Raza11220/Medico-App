import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/core/utils/feedback.dart';

class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({super.key});

  @override
  Widget build(BuildContext context) {
    final owner = personal;
    final ref = owner.collection('privateImages').doc('avatar');
    return ProfilePhotoEditor(
      key: ValueKey(ref.path),
      watch: () => ref.snapshots().map((doc) => privatePhotoBytes(doc.data())),
      pick: () async {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        );
        return file == null ? null : compressPrivatePhoto(file, avatar: true);
      },
      write: (bytes) async {
        if (personal.id != owner.id) {
          throw StateError('Please reopen your profile.');
        }
        if (bytes == null) {
          await ref.delete();
        } else {
          await ref.set({'bytes': Blob(bytes)});
        }
      },
    );
  }
}

class ProfilePhotoEditor extends StatefulWidget {
  const ProfilePhotoEditor({
    super.key,
    required this.watch,
    required this.pick,
    required this.write,
  });

  final Stream<Uint8List?> Function() watch;
  final Future<Uint8List?> Function() pick;
  final Future<void> Function(Uint8List?) write;

  @override
  State<ProfilePhotoEditor> createState() => _ProfilePhotoEditorState();
}

class _ProfilePhotoEditorState extends State<ProfilePhotoEditor> {
  late Stream<Uint8List?> photos = widget.watch();
  String? progress;

  Future<void> _edit({required bool remove}) async {
    if (progress != null) return;
    var stage = remove ? 'remove the photo' : 'prepare the photo';
    setState(() => progress = remove ? 'Removing photo…' : 'Choosing photo…');
    try {
      Uint8List? bytes;
      if (!remove) {
        bytes = await widget.pick();
        if (!mounted || bytes == null) return;

        stage = 'save the photo';
        setState(() => progress = 'Saving photo…');
      }
      await widget.write(bytes);
      if (mounted) {
        showMessage(
          context,
          remove ? 'Private photo removed.' : 'Private photo saved.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      final reason = switch (error) {
        FirebaseException e => e.code,
        PlatformException e => e.code,
        _ => error.runtimeType.toString(),
      };
      showMessage(
        context,
        error is StateError ? error.message : 'Could not $stage ($reason).',
      );
    } finally {
      if (mounted) setState(() => progress = null);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Uint8List?>(
    stream: photos,
    builder: (_, snapshot) {
      final bytes = snapshot.data;
      final busy = progress != null;
      return Column(
        children: [
          CircleAvatar(
            key: ObjectKey(bytes),
            radius: 42,
            backgroundImage: bytes == null ? null : MemoryImage(bytes),
            child: bytes == null ? const Icon(Icons.person_outline) : null,
          ),
          if (snapshot.hasError)
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() => photos = widget.watch()),
              child: const Text('Photo unavailable. Retry'),
            ),
          if (busy) Text(progress!),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: busy ? null : () => _edit(remove: false),
                child: const Text('Change private photo'),
              ),
              if (bytes != null)
                OutlinedButton(
                  onPressed: busy ? null : () => _edit(remove: true),
                  child: const Text('Remove'),
                ),
            ],
          ),
        ],
      );
    },
  );
}
