import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickVisitPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 512,
    maxHeight: 512,
    requestFullMetadata: false,
    imageQuality: 76,
  );
  if (file == null) return null;
  if (await file.length() > 1800000) {
    throw StateError('Choose a JPEG up to 1.8 MB.');
  }
  return compute(prepareVisitPhoto, await file.readAsBytes());
}

Uint8List prepareVisitPhoto(Uint8List bytes) {
  const error = 'Choose a readable JPEG up to 1.8 MB.';
  if (bytes.length > 1800000 ||
      bytes.length < 3 ||
      bytes[0] != 255 ||
      bytes[1] != 216) {
    throw StateError(error);
  }
  try {
    final decoder = img.JpegDecoder();
    final info = decoder.startDecode(bytes);
    if (info == null || info.width > 1024 || info.height > 1024) {
      throw StateError(error);
    }
    final decoded = decoder.decodeFrame(0);
    if (decoded == null) throw StateError(error);
    final photo = img.bakeOrientation(decoded);
    // Send only re-encoded pixels, without GPS or camera metadata.
    photo.exif = img.ExifData();
    photo.iccProfile = null;
    return img.encodeJpg(photo, quality: 85);
  } catch (_) {
    throw StateError(error);
  }
}
