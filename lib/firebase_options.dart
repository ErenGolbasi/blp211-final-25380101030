// Firebase proje bilgileri (okibi-mobil). Gizli değildir: verileri bu anahtarlar
// değil, giriş ve firestore.rules korur.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => switch (defaultTargetPlatform) {
    TargetPlatform.android => android,
    TargetPlatform.iOS => ios,
    _ => throw UnsupportedError('Okibi yalnız Android ve iOS içindir'),
  };

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAjmzbCoWKiCyx-XIMN-eiY1GXXU4g1V7Y',
    appId: '1:980610518520:android:2ab2f637b1fcc929cc9a0d',
    messagingSenderId: '980610518520',
    projectId: 'okibi-mobil',
    storageBucket: 'okibi-mobil.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB19hTZGw4jSkLnBu5wrwmooOWuPD8qT8I',
    appId: '1:980610518520:ios:eff874a559a0301acc9a0d',
    messagingSenderId: '980610518520',
    projectId: 'okibi-mobil',
    storageBucket: 'okibi-mobil.firebasestorage.app',
    iosBundleId: 'com.erengolbasi.okibi',
    iosClientId: '980610518520-9oe8lrfvpr2od6ncou130ccph86tpr1a.apps.googleusercontent.com',
  );
}
