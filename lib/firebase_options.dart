// ─────────────────────────────────────────────────────────────────────────────
// IMPORTANT: This file is a PLACEHOLDER.
//
// Run the following commands to generate the real version:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// That will replace this file with your real Firebase configuration
// for Android, iOS, and Web.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions not configured for this platform. '
          'Run: flutterfire configure',
        );
    }
  }

  // ── Replace these with your real values from flutterfire configure ──
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCCJFJ6SVJr_Ly_WqLov-hw-gxIFwJVN8c',
    appId: '1:621401079980:web:cd027eeac1a50a936f9f09',
    messagingSenderId: '621401079980',
    projectId: 'predictx-ca3a1',
    authDomain: 'predictx-ca3a1.firebaseapp.com',
    storageBucket: 'predictx-ca3a1.firebasestorage.app',
    measurementId: 'G-JF98DYPB3D',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDKzUVlzENLGHaTQurrgqOTTLVKeLN3TtI',
    appId: '1:621401079980:android:b5d5414c59cf48246f9f09',
    messagingSenderId: '621401079980',
    projectId: 'predictx-ca3a1',
    storageBucket: 'predictx-ca3a1.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    iosBundleId: 'com.yourcompany.predictiveMaintenance',
  );
}