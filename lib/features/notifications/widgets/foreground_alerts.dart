import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

class ForegroundAlerts extends StatefulWidget {
  const ForegroundAlerts({
    super.key,
    required this.messages,
    required this.child,
  });

  final Stream<RemoteMessage> messages;
  final Widget child;

  @override
  State<ForegroundAlerts> createState() => _ForegroundAlertsState();
}

class _ForegroundAlertsState extends State<ForegroundAlerts> {
  late StreamSubscription<RemoteMessage> _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.messages.listen(_showAlert);
  }

  @override
  void didUpdateWidget(ForegroundAlerts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.messages != widget.messages) {
      _subscription.cancel();
      _subscription = widget.messages.listen(_showAlert);
    }
  }

  void _showAlert(RemoteMessage message) {
    if (!mounted || message.notification == null) return;
    // Keep private details out of banners, including messages sent by console.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Medico received a new notification.'),
        showCloseIcon: true,
      ),
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
