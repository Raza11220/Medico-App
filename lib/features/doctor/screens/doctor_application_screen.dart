import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/form_field.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class DoctorApplicationScreen extends StatelessWidget {
  const DoctorApplicationScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ref = db.collection('doctorApplications').doc(account.uid);
    return ScreenLayout('Doctor verification', [
      Text(
        'Join Medico care',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const Text('Complete your professional profile.'),
      FirestoreDocument(
        ref,
        (data) => VerificationForm(
          key: ValueKey((ref.id, data['status'])),
          data: data,
          initialName: account.displayName ?? '',
          submit: (fields) async {
            await ref.set({
              ...fields,
              'status': 'pending',
              'updatedAt': serverTimestamp,
            });
            if (context.mounted) showMessage(context, 'Application submitted.');
          },
        ),
      ),
    ], keepFieldsMounted: true);
  }
}

class VerificationForm extends StatefulWidget {
  const VerificationForm({
    super.key,
    required this.data,
    required this.initialName,
    required this.submit,
  });
  final DocumentData data;
  final String initialName;
  final Future<void> Function(DocumentData) submit;
  @override
  State<VerificationForm> createState() => _VerificationFormState();
}

class _VerificationFormState extends State<VerificationForm> {
  late final fields = <String, String>{
    'name': widget.data['name'] ?? widget.initialName,
    for (final key in ['specialty', 'qualification', 'registration'])
      key: widget.data[key] ?? '',
  };
  final images = <String, Uint8List>{};
  bool busy = false;
  Future<void> _pick(String key) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 84,
      );
      if (file == null) return;
      final bytes = await compressPrivatePhoto(file);
      if (bytes.length > 358400) {
        throw StateError('Crop the image or select a smaller copy.');
      }
      if (mounted) images[key] = bytes;
    } on StateError catch (error) {
      if (mounted) showMessage(context, error.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Choose a readable JPEG or PNG.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _attachment(String key, String label) => Card.outlined(
    color: Colors.white,
    child: ListTile(
      title: Text(label),
      subtitle: Text(
        images[key] == null ? 'Choose a JPEG or PNG' : 'Tap to replace',
      ),
      onTap: () => _pick(key),
      leading: images[key] == null
          ? const Icon(Icons.upload_file)
          : Image.memory(images[key]!, width: 44),
      trailing: images[key] == null
          ? null
          : IconButton(
              tooltip: 'Remove $label',
              onPressed: () => setState(() => images.remove(key)),
              icon: const Icon(Icons.close),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final status = widget.data['status'];
    final locked = status == 'pending' || status == 'approved';
    return AbsorbPointer(
      absorbing: busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(
            spacing: 8,
            children: [
              const Chip(
                label: Text('Profile & documents'),
                backgroundColor: Color(0xffdef5f5),
              ),
              Chip(
                label: Text(switch (status) {
                  'pending' => 'Review pending',
                  'approved' => 'Approved',
                  'rejected' => 'Declined',
                  _ => 'Not submitted',
                }),
              ),
            ],
          ),
          if (locked) ...[
            Text(
              fields['name']!,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(fields['specialty']!),
            Text(
              status == 'pending'
                  ? 'Your application is with the administrator.'
                  : 'Your professional profile has been approved.',
            ),
          ] else ...[
            const Text(
              'Your registration number and optional documents are visible only to you and reviewers. Reattach documents when resubmitting.',
            ),
            for (final item in const [
              ('name', 'Full name', 100),
              ('specialty', 'Specialty', 150),
              ('registration', 'Registration number', 200),
              ('qualification', 'Qualification', 500),
            ])
              buildTextField(
                item.$2,
                (v) => fields[item.$1] = v,
                initial: fields[item.$1]!,
                limit: item.$3,
              ),
            _attachment('degreeImage', 'Medical degree'),
            _attachment('certificateImage', 'Registration certificate'),
            if (busy) const LinearProgressIndicator(),
            AsyncButton('Submit for verification', () async {
              if (busy) return;
              if (fields.values.any((v) => v.trim().isEmpty)) {
                throw StateError('Complete every text field.');
              }
              setState(() => busy = true);
              try {
                await widget.submit({
                  for (final entry in fields.entries)
                    entry.key: entry.value.trim(),
                  for (final entry in images.entries)
                    entry.key: Blob(entry.value),
                });
              } finally {
                if (mounted) setState(() => busy = false);
              }
            }),
            const Text(
              'Your public profile appears after admin approval.',
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
