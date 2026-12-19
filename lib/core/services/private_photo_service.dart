import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const maxPrivatePhotoBytes = 700 * 1024;

Future<Uint8List> compressPrivatePhoto(
  XFile file, {
  bool avatar = false,
}) async {
  if (await file.length() > 8 * 1024 * 1024) {
    throw StateError('Choose a JPEG or PNG up to 8 MB.');
  }
  final input = await file.readAsBytes();
  if (input.isEmpty) throw StateError('The selected image is empty.');
  if (avatar) return _prepareAvatar(input);
  return compute(encodePrivatePhoto, (input, 1800));
}

// Decode the original once, without relying on Android gallery resizing.
// Converting pixels to a new JPEG also drops EXIF and location metadata.
Future<Uint8List> _prepareAvatar(Uint8List bytes) async {
  ui.Codec? codec;
  ui.Image? frame;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        if (w <= 512 && h <= 512) return const ui.TargetImageSize();
        return w >= h
            ? const ui.TargetImageSize(width: 512)
            : const ui.TargetImageSize(height: 512);
      },
    );
    frame = (await codec.getNextFrame()).image;
    final pixels = await frame.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (pixels == null) throw const FormatException();
    final image = img.Image.fromBytes(
      width: frame.width,
      height: frame.height,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    final result = img.encodeJpg(image, quality: 85);
    if (result.length <= maxPrivatePhotoBytes) return result;
  } catch (_) {
    // Some platforms support different JPEG variants in the Dart decoder.
    try {
      return encodePrivatePhoto((bytes, 512));
    } catch (_) {
      throw StateError(
        'Cannot decode this photo. Choose a different JPEG or PNG.',
      );
    }
  } finally {
    frame?.dispose();
    codec?.dispose();
  }
  throw StateError('Image is too large. Crop the photo and try again.');
}

Uint8List encodePrivatePhoto((Uint8List, int) request) {
  final (bytes, edge) = request;
  try {
    final img.Decoder decoder = bytes.first == 137
        ? img.PngDecoder()
        : img.JpegDecoder();
    final info = decoder.startDecode(bytes);
    if (info == null || info.width * info.height > 16000000) {
      throw StateError('Choose a JPEG or PNG up to 16 megapixels.');
    }
    final source = img.bakeOrientation(decoder.decodeFrame(0)!);
    final wide = source.width >= source.height;
    final photo = source.width <= edge && source.height <= edge
        ? source
        : img.copyResize(
            source,
            width: wide ? edge : null,
            height: wide ? null : edge,
            interpolation: img.Interpolation.average,
          );
    photo.exif = img.ExifData();
    photo.iccProfile = null;
    for (final quality in [90, 82, 72]) {
      final result = img.encodeJpg(photo, quality: quality);
      if (result.length <= maxPrivatePhotoBytes) return result;
    }
  } on StateError {
    rethrow;
  } catch (_) {
    throw StateError('Choose a readable JPEG or PNG.');
  }
  throw StateError('Image is too large. Crop the photo and try again.');
}

Future<Uint8List?> readPrivatePhoto(
  DocumentReference<Map<String, dynamic>> ref,
) async {
  return privatePhotoBytes((await ref.get()).data());
}

Uint8List? privatePhotoBytes(Map<String, dynamic>? document) {
  final data = document?['bytes'];
  if (data == null) return null;
  if (data is! Blob || data.bytes.length > maxPrivatePhotoBytes) {
    throw StateError('Image unavailable.');
  }
  return data.bytes;
}
