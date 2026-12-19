import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/services/firestore_service.dart';

User get account => FirebaseAuth.instance.currentUser!;
Future<void> disablePush() async {
  if (!supportsDevicePush) return;
  final user = personal;
  final messaging = FirebaseMessaging.instance;
  // The current Admin SDK multicast sender expects registration tokens.
  // ignore: deprecated_member_use
  final token = await messaging.getToken();
  if (token != null) await user.collection('devices').doc(token).delete();
  // ignore: deprecated_member_use
  await messaging.deleteToken();
}

Future<void> signOut() async {
  try {
    await disablePush().timeout(const Duration(seconds: 4));
  } catch (_) {}
  await FirebaseAuth.instance.signOut();
}
