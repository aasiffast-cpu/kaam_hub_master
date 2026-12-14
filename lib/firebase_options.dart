import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase options generated from your google-services.json file for kaam-hub-master.
class DefaultFirebaseOptions {
  static bool get isConfigured {
    final opts = currentPlatform;
    return !opts.apiKey.startsWith('REPLACE_WITH_') &&
        !opts.projectId.startsWith('REPLACE_WITH_') &&
        !opts.appId.contains('000000000000');
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCjbDTWT4GNoC8XP1RLMFNvu5DXuGNfCHg',
    appId: '1:581918062716:web:e1897067bed6b6b3d271f9',
    messagingSenderId: '581918062716',
    projectId: 'kaam-hub-master',
    authDomain: 'kaam-hub-master.firebaseapp.com',
    storageBucket: 'kaam-hub-master.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCjbDTWT4GNoC8XP1RLMFNvu5DXuGNfCHg',
    appId: '1:581918062716:android:e1897067bed6b6b3d271f9',
    messagingSenderId: '581918062716',
    projectId: 'kaam-hub-master',
    storageBucket: 'kaam-hub-master.firebasestorage.app',
  );
}
