// File generated for VéloSf Firebase configuration.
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
    apiKey: 'AIzaSyA_VeloSfWebApiKey2026Sfax',
    appId: '1:1029384756:web:8dd2d88188a04541',
    messagingSenderId: '1029384756',
    projectId: 'velosf-sfax',
    authDomain: 'velosf-sfax.firebaseapp.com',
    storageBucket: 'velosf-sfax.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB_VeloSfAndroidApiKey2026Sfax',
    appId: '1:1029384756:android:8dd2d88188a04541',
    messagingSenderId: '1029384756',
    projectId: 'velosf-sfax',
    storageBucket: 'velosf-sfax.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC_VeloSfIosApiKey2026Sfax',
    appId: '1:1029384756:ios:8dd2d88188a04541',
    messagingSenderId: '1029384756',
    projectId: 'velosf-sfax',
    storageBucket: 'velosf-sfax.appspot.com',
    iosBundleId: 'com.example.velosf',
  );
}
