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
    apiKey: 'AIzaSyC521v5Ghm4epUnxeSs9b00h1Q48DMeEbo',
    appId: '1:347647104231:web:17a0ee2b22b4c731db7e42',
    messagingSenderId: '347647104231',
    projectId: 'app-project-494020',
    authDomain: 'app-project-494020.firebaseapp.com',
    storageBucket: 'app-project-494020.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAuJQKrdT4LFXocmDs8jFyo6ljomqFYVes',
    appId: '1:347647104231:android:959610ddf6b51124db7e42',
    messagingSenderId: '347647104231',
    projectId: 'app-project-494020',
    storageBucket: 'app-project-494020.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAuJQKrdT4LFXocmDs8jFyo6ljomqFYVes',
    appId: '1:347647104231:ios:YOUR_IOS_APP_ID',
    messagingSenderId: '347647104231',
    projectId: 'app-project-494020',
    storageBucket: 'app-project-494020.firebasestorage.app',
    iosBundleId: 'com.example.parking_finder',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAuJQKrdT4LFXocmDs8jFyo6ljomqFYVes',
    appId: '1:347647104231:macos:YOUR_MACOS_APP_ID',
    messagingSenderId: '347647104231',
    projectId: 'app-project-494020',
    storageBucket: 'app-project-494020.firebasestorage.app',
  );
}