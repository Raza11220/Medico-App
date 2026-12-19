import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      TargetPlatform.windows => windows,
      _ => throw UnsupportedError(
        'Medico supports Android, iOS, Windows and web.',
      ),
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBwo9NngKhFxwdC84LoFbpiezn-YtuYZtI',
    appId: '1:894497703553:android:81ab91cae9060f225f6f80',
    messagingSenderId: '894497703553',
    projectId: 'medico-34a64',
    storageBucket: 'medico-34a64.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAZjgYUS9M9cyP3RWIE_eLITDKZpZBwQQ0',
    appId: '1:894497703553:web:ecfa6d2073a4c8d45f6f80',
    messagingSenderId: '894497703553',
    projectId: 'medico-34a64',
    authDomain: 'medico-34a64.firebaseapp.com',
    storageBucket: 'medico-34a64.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAZjgYUS9M9cyP3RWIE_eLITDKZpZBwQQ0',
    appId: '1:894497703553:web:aab7d8a1f5288bb75f6f80',
    messagingSenderId: '894497703553',
    projectId: 'medico-34a64',
    authDomain: 'medico-34a64.firebaseapp.com',
    storageBucket: 'medico-34a64.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDm2ATI2e3YJm4Zb2pXRocjTkaEZ9j4u7Q',
    appId: '1:894497703553:ios:559bf7264ce6bf7a5f6f80',
    messagingSenderId: '894497703553',
    projectId: 'medico-34a64',
    storageBucket: 'medico-34a64.firebasestorage.app',
    iosBundleId: 'com.medico.medico',
  );
}
