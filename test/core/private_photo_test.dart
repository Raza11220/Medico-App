import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:medico/core/widgets/profile_photo.dart';

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:medico/core/services/private_photo_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('profile replaces, removes and restores a private photo', (
    tester,
  ) async {
    final stream = StreamController<Uint8List?>();
    addTearDown(stream.close);
    final old = img.encodePng(img.Image(width: 10, height: 10));
    final next = img.encodePng(img.Image(width: 20, height: 10));
    final writes = <Uint8List?>[];
    final pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePhotoEditor(
            watch: () => stream.stream,
            pick: () async => next,
            write: (bytes) async {
              writes.add(bytes);
              stream.add(bytes);
              if (writes.length == 1) await pending.future;
            },
          ),
        ),
      ),
    );
    stream.add(old);
    await tester.pumpAndSettle();
    Uint8List? shown() =>
        (tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage
                as MemoryImage?)
            ?.bytes;
    expect(shown(), same(old));
    await tester.tap(find.text('Change private photo'));
    await tester.pumpAndSettle();
    expect(writes, hasLength(1));
    expect(shown(), same(next));
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    pending.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(writes.last, isNull);
    expect(shown(), isNull);
    expect(find.text('Remove'), findsNothing);
    await tester.tap(find.text('Change private photo'));
    await tester.pumpAndSettle();
    expect(writes, hasLength(3));
    expect(shown(), same(next));
    await tester.pumpWidget(const SizedBox());
  });
  test(
    'gallery avatar handles portrait JPEG and PNG without native resizing',
    () async {
      final source = img.Image(width: 600, height: 800);
      source.exif.imageIfd.make = 'Test camera';
      for (final bytes in [img.encodeJpg(source), img.encodePng(source)]) {
        final encoded = await compressPrivatePhoto(
          XFile.fromData(bytes),
          avatar: true,
        );
        final result = img.decodeJpg(encoded)!;
        expect(result.width, 384);
        expect(result.height, 512);
        expect(result.exif.isEmpty, isTrue);
        expect(encoded.length, lessThanOrEqualTo(maxPrivatePhotoBytes));
      }
    },
  );
  test('private photo fits its limit and removes camera metadata', () {
    final source = img.Image(width: 600, height: 300);
    source.exif.imageIfd.make = 'Synthetic camera';
    for (final bytes in [img.encodeJpg(source), img.encodePng(source)]) {
      final result = encodePrivatePhoto((bytes, 512));
      expect(result.length, lessThanOrEqualTo(maxPrivatePhotoBytes));
      final photo = img.decodeJpg(result)!;
      expect(photo.width, 512);
      expect(photo.height, 256);
      expect(photo.exif.isEmpty, isTrue);
    }
  });

  test('unreadable attachments are rejected', () {
    expect(() => encodePrivatePhoto((Uint8List(10), 512)), throwsStateError);
  });
}
