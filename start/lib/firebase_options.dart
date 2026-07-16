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
      case TargetPlatform.macOS:
        return macos;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBizgfSrRQr3_cfvXFKfCa5n0f2mKioRjo',
    appId: '1:493413081158:web:7221c61ed01715ca8e6a47',
    messagingSenderId: '493413081158',
    projectId: 'food-recipe-4c1bb',
    authDomain: 'food-recipe-4c1bb.firebaseapp.com',
    storageBucket: 'food-recipe-4c1bb.firebasestorage.app',
    measurementId: 'G-JFHN2NX8VG',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBb79gcQu9UixdRmoQbEMGGESXSDwB9n5o',
    appId: '1:493413081158:android:15d3e980a792baa78e6a47',
    messagingSenderId: '493413081158',
    projectId: 'food-recipe-4c1bb',
    storageBucket: 'food-recipe-4c1bb.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA2L7vRL1P7ufBaXjrKG-_YK6D3iELrpnM',
    appId: '1:493413081158:ios:88582d1bb09bf7d68e6a47',
    messagingSenderId: '493413081158',
    projectId: 'food-recipe-4c1bb',
    storageBucket: 'food-recipe-4c1bb.firebasestorage.app',
    androidClientId: '493413081158-ehj4fla01ncnjckucsl7n14lcnvfm83p.apps.googleusercontent.com',
    iosClientId: '493413081158-f87m1h8pidr2em6nd047spsqr90phn69.apps.googleusercontent.com',
    iosBundleId: 'com.example.firebaseAuthFlutterfireUi',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyA2L7vRL1P7ufBaXjrKG-_YK6D3iELrpnM',
    appId: '1:493413081158:ios:88582d1bb09bf7d68e6a47',
    messagingSenderId: '493413081158',
    projectId: 'food-recipe-4c1bb',
    storageBucket: 'food-recipe-4c1bb.firebasestorage.app',
    androidClientId: '493413081158-ehj4fla01ncnjckucsl7n14lcnvfm83p.apps.googleusercontent.com',
    iosClientId: '493413081158-f87m1h8pidr2em6nd047spsqr90phn69.apps.googleusercontent.com',
    iosBundleId: 'com.example.firebaseAuthFlutterfireUi',
  );
}
