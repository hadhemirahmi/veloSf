// File generated for VéloSf Firebase configuration (project: velosf-38739).
// Supports Web, Android, iOS and fallback emulator configurations.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC07Ik7aUcCbUAmBNLSfD5M-a3lLIZrjP0',
    appId: '1:89290120001:web:766673c2f8942897a29fc0',
    messagingSenderId: '89290120001',
    projectId: 'velosf-38739',
    authDomain: 'velosf-38739.firebaseapp.com',
    storageBucket: 'velosf-38739.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC07Ik7aUcCbUAmBNLSfD5M-a3lLIZrjP0',
    appId: '1:89290120001:android:766673c2f8942897a29fc0',
    messagingSenderId: '89290120001',
    projectId: 'velosf-38739',
    storageBucket: 'velosf-38739.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC07Ik7aUcCbUAmBNLSfD5M-a3lLIZrjP0',
    appId: '1:89290120001:ios:766673c2f8942897a29fc0',
    messagingSenderId: '89290120001',
    projectId: 'velosf-38739',
    storageBucket: 'velosf-38739.firebasestorage.app',
    iosBundleId: 'com.example.velosf',
  );
}
