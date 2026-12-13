import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/firestore_list.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenLayout('Notifications', [
    AsyncButton('Enable push on this device', () async {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus != AuthorizationStatus.authorized) {
        throw StateError('Allow notifications in device settings.');
      }
      // Match the Admin SDK multicast registration token used by the server.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null) throw StateError('Device token unavailable.');
      await personal.collection('devices').doc(token).set({'token': token});
      if (context.mounted) showMessage(context, 'Push enabled.');
    }),
    AsyncButton('Disable push on this device', disablePush),
    FirestoreList(
      personal.collection('notifications'),
      'No updates yet.',
      (d) => ActionTile(
        d.data()['title'] ?? 'Update',
        formatVisitTime(context, d.data()['createdAt']),
        d.data()['read'] == true
            ? Icons.done_all
            : Icons.notifications_active_outlined,
        () async {
          try {
            await d.reference.update({'read': true});
          } catch (_) {
            if (context.mounted) {
              showMessage(context, 'Could not mark as read.');
            }
          }
        },
      ),
    ),
  ]);
}
