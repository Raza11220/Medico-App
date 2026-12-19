import 'dart:convert';

import 'package:image/image.dart' as img;
import 'package:medico/features/visit_assistant/services/visit_photo.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medico/features/visit_assistant/services/local_symptom_assistant.dart';

void main() {
  test(
    'photo is processed locally and untrusted observations are rejected',
    () async {
      final raw = img.Image(width: 32, height: 32);
      raw.exif.imageIfd.make = 'Private camera';
      final photo = prepareVisitPhoto(img.encodeJpg(raw));
      expect(img.decodeJpg(photo)!.exif.isEmpty, isTrue);
      late http.Request sent;
      var observation = 'spots';
      final model = LocalSymptomAssistant(
        createClient: () => MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({
              'message': {
                'content': jsonEncode({
                  'observation': observation,
                  'questions': ['skin', 'products', 'spread'],
                }),
              },
            }),
            200,
          );
        }),
      );
      final result = await model.analyze('sample', consent: true, photo: photo);
      expect(result.observation, contains('spots'));
      expect(jsonDecode(sent.body)['messages'].last['images'], [
        base64Encode(photo),
      ]);
      expect(sent.url.host, '127.0.0.1');
      observation = 'unsafe output';
      await expectLater(
        model.analyze('sample', consent: true, photo: photo),
        throwsStateError,
      );
      await expectLater(
        model.analyze('sample', consent: false, photo: photo),
        throwsStateError,
      );
      expect(() => prepareVisitPhoto(img.encodePng(raw)), throwsStateError);
    },
  );
  test('requires consent and notes before accessing the device port', () async {
    final assistant = LocalSymptomAssistant(
      createClient: () => fail('Unexpected connection'),
    );
    await expectLater(
      assistant.prepare('sample', consent: false),
      throwsStateError,
    );
    await expectLater(assistant.prepare(' ', consent: true), throwsStateError);
  });

  test(
    'sends text only to loopback and shows only approved questions',
    () async {
      late http.Request sent;
      final assistant = LocalSymptomAssistant(
        createClient: () => MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({
              'message': {
                'content': jsonEncode({
                  'questions': ['sleep', 'pain', 'impact'],
                  'extra': 'untrusted text',
                }),
              },
            }),
            200,
          );
        }),
      );
      final result = await assistant.prepare('sar dard', consent: true);
      expect(sent.url.toString(), 'http://127.0.0.1:11434/api/chat');
      expect(sent.followRedirects, isFalse);
      expect(jsonDecode(sent.body)['messages'].last['content'], 'sar dard');
      expect(result, contains('sleep'));
      expect(result.split('\n\n'), hasLength(3));
      expect(result, isNot(contains('untrusted')));
    },
  );

  test('rejects unknown, duplicated and malformed selections', () async {
    for (final content in [
      '{"questions":["pain","sleep","unknown"]}',
      '{"questions":["pain","pain","sleep"]}',
      'invalid',
    ]) {
      final assistant = LocalSymptomAssistant(
        createClient: () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'message': {'content': content},
            }),
            200,
          ),
        ),
      );
      await expectLater(
        assistant.prepare('test', consent: true),
        throwsStateError,
      );
    }
  });

  test('connection failure does not trigger a cloud retry', () async {
    var attempts = 0;
    final assistant = LocalSymptomAssistant(
      createClient: () => MockClient((_) async {
        attempts++;
        throw http.ClientException('offline');
      }),
    );
    await expectLater(
      assistant.prepare('test', consent: true),
      throwsStateError,
    );
    expect(attempts, 1);
  });
}
