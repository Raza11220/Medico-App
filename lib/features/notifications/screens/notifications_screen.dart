import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/feedback.dart';
import 'package:medico/core/widgets/section_filters.dart';
import 'package:medico/core/widgets/async_button.dart';
import 'package:medico/core/widgets/screen_layout.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final inbox = personal.collection('notifications');
  late final updates = inbox.orderBy('createdAt', descending: true).snapshots();

  Future<void> _markRead(List<String> ids) async {
    for (var offset = 0; offset < ids.length; offset += 400) {
      final batch = db.batch();
      for (final id in ids.skip(offset).take(400)) {
        batch.update(inbox.doc(id), {'read': true});
      }
      await batch.commit();
    }
  }

  @override
  Widget build(BuildContext context) => ScreenLayout('Notifications', [
    Text(
      'Stay up to date',
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const Text('Your appointments and care updates.'),
    ExpansionTile(
      title: const Text('Push preferences'),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      children: [
        if (supportsDevicePush) ...[
          AsyncButton('Enable push on this device', () async {
            final messaging = FirebaseMessaging.instance;
            final permission = await messaging.requestPermission();
            if (permission.authorizationStatus !=
                AuthorizationStatus.authorized) {
              throw StateError('Allow notifications in device settings.');
            }
            // Match the Admin SDK multicast registration token used by the server.
            // ignore: deprecated_member_use
            final token = await messaging.getToken();
            if (token == null) throw StateError('Device token unavailable.');
            await personal.collection('devices').doc(token).set({
              'token': token,
            });
            if (context.mounted) showMessage(context, 'Push enabled.');
          }),
          AsyncButton('Disable push on this device', disablePush),
        ] else
          const Text(
            'Updates appear here. Device push is unavailable on this build.',
          ),
      ],
    ),
    StreamBuilder(
      stream: updates,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load notifications. Check your connection.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return NotificationInbox(
          notices: {for (final doc in snapshot.data!.docs) doc.id: doc.data()},
          markRead: _markRead,
        );
      },
    ),
  ], keepFieldsMounted: true);
}

class NotificationInbox extends StatefulWidget {
  const NotificationInbox({
    super.key,
    required this.notices,
    required this.markRead,
  });
  final Map<String, DocumentData> notices;
  final Future<void> Function(List<String>) markRead;
  @override
  State<NotificationInbox> createState() => _NotificationInboxState();
}

class _NotificationInboxState extends State<NotificationInbox> {
  bool appointmentsOnly = false;
  bool busy = false;

  Future<void> _mark(List<String> ids) async {
    if (busy || ids.isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.markRead(ids);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not mark updates as read. Please retry.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.notices.entries.where((entry) {
      final title = (entry.value['title'] ?? '').toString().toLowerCase();
      return !appointmentsOnly ||
          title.startsWith('appointment ') ||
          title.startsWith('upcoming appointment') ||
          title.startsWith('consultation starts');
    }).toList();
    final unread = [
      for (final e in visible)
        if (e.value['read'] != true) e.key,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SectionFilters(
              options: const {false: 'All', true: 'Appointments'},
              selected: appointmentsOnly,
              onChanged: (v) => setState(() => appointmentsOnly = v),
            ),
            TextButton(
              onPressed: busy || unread.isEmpty ? null : () => _mark(unread),
              child: Text(busy ? 'Saving...' : 'Mark all read'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          Text(
            appointmentsOnly
                ? 'No appointment updates yet.'
                : 'No updates yet.',
          ),
        for (final entry in visible)
          Card.outlined(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            color: Colors.white,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 16,
              ),
              leading: entry.value['read'] == true
                  ? const Icon(Icons.done_all, size: 18, semanticLabel: 'Read')
                  : Icon(
                      Icons.circle,
                      size: 10,
                      color: Theme.of(context).colorScheme.primary,
                      semanticLabel: 'Unread',
                    ),
              minLeadingWidth: 18,
              title: Text(
                entry.value['title'] ?? 'Update',
                style: TextStyle(
                  fontWeight: entry.value['read'] == true
                      ? FontWeight.normal
                      : FontWeight.bold,
                ),
              ),
              subtitle: Text(
                formatVisitTime(context, entry.value['createdAt']),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 12,
                ),
              ),
              onTap: busy || entry.value['read'] == true
                  ? null
                  : () => _mark([entry.key]),
            ),
          ),
      ],
    );
  }
}
