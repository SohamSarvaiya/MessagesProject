// ============================================================
// AUTO-GENERATED FILE — Replace with your own firebase_options.dart
// Run: flutterfire configure
// in the app_b directory after setting up your Firebase project.
// ============================================================
//
// HOW TO GENERATE:
//   1. Install FlutterFire CLI:  dart pub global activate flutterfire_cli
//   2. cd app_b
//   3. flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
//   4. This file will be auto-generated with your real credentials.
//
// NOTE: App A and App B can share the same Firebase project,
//       but must have different Android package names:
//       App A: com.example.app_a
//       App B: com.example.app_b
//       Both apps must be registered in Firebase Console.
//
// PLACEHOLDER BELOW — will not work until replaced!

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
        throw UnsupportedError('Unsupported platform');
    }
  }

  // 🔴 REPLACE ALL VALUES BELOW with output from: flutterfire configure
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    iosClientId: 'YOUR_IOS_CLIENT_ID',
    iosBundleId: 'com.example.appB',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: 'YOUR_WEB_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
  );
}
