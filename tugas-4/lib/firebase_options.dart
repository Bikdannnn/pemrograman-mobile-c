// Konfigurasi Firebase Options untuk FoodView (kuliner_kita).
// Jalankan `flutterfire configure` di folder tugas-4 untuk menimpa file ini
// dengan kredensial project Firebase milik Anda, atau isi nilai di bawah ini
// secara manual dari Firebase Console -> Project Settings -> Your apps.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  /// Mengecek apakah kredensial Firebase asli sudah diisi (bukan placeholder).
  static bool get isConfigured {
    try {
      final opts = currentPlatform;
      return opts.apiKey.isNotEmpty &&
          !opts.apiKey.startsWith('YOUR_') &&
          opts.projectId.isNotEmpty &&
          !opts.projectId.startsWith('YOUR_') &&
          opts.appId.isNotEmpty &&
          !opts.appId.startsWith('YOUR_');
    } catch (_) {
      return false;
    }
  }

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
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions tidak didukung pada platform ini.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD4eUOnMfGoPi6OP7LIfKIAP-ww12yYdU4',
    appId: '1:630167242844:web:789b9044c059032dcf3e99',
    messagingSenderId: '630167242844',
    projectId: 'pem-mobile-3c76e',
    authDomain: 'pem-mobile-3c76e.firebaseapp.com',
    storageBucket: 'pem-mobile-3c76e.firebasestorage.app',
    measurementId: 'G-KQZCQ5LBPC',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCCzqiVl8n3IegYhzYhV6UZDVYZDjGsLRY',
    appId: '1:630167242844:android:bfeb6b93359189afcf3e99',
    messagingSenderId: '630167242844',
    projectId: 'pem-mobile-3c76e',
    storageBucket: 'pem-mobile-3c76e.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB8YJ8qmfXZKVlvVfBRzycC_ERPVTzk3qU',
    appId: '1:630167242844:ios:b3c6e9b2146c9c23cf3e99',
    messagingSenderId: '630167242844',
    projectId: 'pem-mobile-3c76e',
    storageBucket: 'pem-mobile-3c76e.firebasestorage.app',
    iosClientId: '630167242844-ig8nf7hriu911379174b163no80vfp7b.apps.googleusercontent.com',
    iosBundleId: 'com.mobilec.tugas4.kulinerKita',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB8YJ8qmfXZKVlvVfBRzycC_ERPVTzk3qU',
    appId: '1:630167242844:ios:b3c6e9b2146c9c23cf3e99',
    messagingSenderId: '630167242844',
    projectId: 'pem-mobile-3c76e',
    storageBucket: 'pem-mobile-3c76e.firebasestorage.app',
    iosClientId: '630167242844-ig8nf7hriu911379174b163no80vfp7b.apps.googleusercontent.com',
    iosBundleId: 'com.mobilec.tugas4.kulinerKita',
  );
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyD4eUOnMfGoPi6OP7LIfKIAP-ww12yYdU4',
    appId: '1:630167242844:web:789b9044c059032dcf3e99',
    messagingSenderId: '630167242844',
    projectId: 'pem-mobile-3c76e',
    authDomain: 'pem-mobile-3c76e.firebaseapp.com',
    storageBucket: 'pem-mobile-3c76e.firebasestorage.app',
    measurementId: 'G-KQZCQ5LBPC',
  );
}
