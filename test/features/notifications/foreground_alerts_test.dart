import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medico/features/notifications/widgets/foreground_alerts.dart';

void main() {
  testWidgets(
    'foreground alerts hide payloads and stop listening on sign-out',
    (tester) async {
      final messages = StreamController<RemoteMessage>.broadcast();
      addTearDown(messages.close);
      await tester.pumpWidget(
        MaterialApp(
          home: ForegroundAlerts(
            messages: messages.stream,
            child: const Scaffold(),
          ),
        ),
      );
      messages.add(const RemoteMessage(data: {'event': 'sync'}));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      messages.add(
        const RemoteMessage(
          notification: RemoteNotification(body: 'private details'),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Medico received a new notification.'), findsOneWidget);
      expect(find.text('private details'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(messages.hasListener, isFalse);
    },
  );
}
