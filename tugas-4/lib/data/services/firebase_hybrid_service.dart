import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/password_hasher.dart';
import '../../firebase_options.dart';
import 'local_notification_service.dart';

/// Top-level background handler untuk Firebase Cloud Messaging (wajib `@pragma('vm:entry-point')`).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty && DefaultFirebaseOptions.isConfigured) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {}
}

/// Model Event Push Notification (In-App & Firebase Cloud Messaging)
class PushNotificationEvent {
  final String title;
  final String body;
  final String category;
  final String? targetScreen;
  final String? restaurantId;
  final String? comment;
  final DateTime timestamp;

  PushNotificationEvent({
    required this.title,
    required this.body,
    this.category = 'FoodView',
    this.targetScreen,
    this.restaurantId,
    this.comment,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Profil akun terautentikasi (baik User maupun Pemilik Restoran)
class AuthAccountProfile {
  final String uid;
  final String email;
  final String role; // 'user' | 'owner'
  final String name;
  final String username;
  final String phone;
  final String restaurantId;
  final String restaurantName;
  final String restaurantAddress;
  final String legalFileName;

  const AuthAccountProfile({
    required this.uid,
    required this.email,
    required this.role,
    required this.name,
    this.username = '',
    this.phone = '',
    this.restaurantId = '',
    this.restaurantName = '',
    this.restaurantAddress = '',
    this.legalFileName = '',
  });

  bool get isOwner => role == 'owner';

  AuthAccountProfile copyWith({
    String? uid,
    String? email,
    String? role,
    String? name,
    String? username,
    String? phone,
    String? restaurantId,
    String? restaurantName,
    String? restaurantAddress,
    String? legalFileName,
  }) {
    return AuthAccountProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      role: role ?? this.role,
      name: name ?? this.name,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      restaurantAddress: restaurantAddress ?? this.restaurantAddress,
      legalFileName: legalFileName ?? this.legalFileName,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'role': role,
        'name': name,
        'username': username,
        'phone': phone,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'restaurantAddress': restaurantAddress,
        'legalFileName': legalFileName,
      };

  factory AuthAccountProfile.fromJson(Map<String, dynamic> json) {
    final role = (json['role'] ?? 'user').toString();
    final rawRestaurantId = (json['restaurantId'] ?? '').toString();
    final uid = (json['uid'] ?? '').toString();
    final resolvedRestaurantId = rawRestaurantId.isNotEmpty
        ? rawRestaurantId
        : (role == 'owner' ? 'r_owner_$uid' : '');
    return AuthAccountProfile(
      uid: uid,
      email: (json['email'] ?? '').toString(),
      role: role,
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      restaurantId: resolvedRestaurantId,
      restaurantName: (json['restaurantName'] ?? '').toString(),
      restaurantAddress: (json['restaurantAddress'] ?? '').toString(),
      legalFileName: (json['legalFileName'] ?? '').toString(),
    );
  }
}

/// Hasil operasi autentikasi (Login / Registrasi)
class AuthResult {
  final bool isSuccess;
  final String? errorMessage;
  final AuthAccountProfile? profile;
  final bool isFirebaseAuth;

  const AuthResult._({
    required this.isSuccess,
    this.errorMessage,
    this.profile,
    this.isFirebaseAuth = false,
  });

  factory AuthResult.success(
    AuthAccountProfile profile, {
    bool isFirebaseAuth = false,
  }) {
    return AuthResult._(
      isSuccess: true,
      profile: profile,
      isFirebaseAuth: isFirebaseAuth,
    );
  }

  factory AuthResult.failure(String message) {
    return AuthResult._(
      isSuccess: false,
      errorMessage: message,
    );
  }
}

/// Service Hybrid Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`):
/// - Jika konfigurasi Firebase asli tersedia (`DefaultFirebaseOptions.isConfigured` atau `google-services.json`),
///   otomatis menggunakan Firebase Auth, Cloud Firestore (`users`, `owners`, `reviews`, `menus`), dan FCM.
/// - Jika belum ada konfigurasi Firebase asli, otomatis berjalan dalam Mode Hybrid Local Auth
///   berbasis `SharedPreferences` dengan validasi kredensial & registrasi nyata tanpa error.
class FirebaseHybridService {
  static final FirebaseHybridService instance = FirebaseHybridService._();
  FirebaseHybridService._();

  static const String _localAccountsKey = 'foodview_local_accounts_v1';
  static const String _localReviewsKey = 'foodview_local_reviews_v1';
  static const String _localRestaurantsKey = 'foodview_local_restaurants_v1';
  static const String _localMenusKey = 'foodview_local_menus_v1';
  static const String _activeSessionKey = 'foodview_active_session_v1';
  static const String _rememberedUserEmailKey = 'foodview_remembered_email_user_v1';
  static const String _rememberedOwnerEmailKey = 'foodview_remembered_email_owner_v1';

  Future<void>? _initFuture;
  bool _isFirebaseConnected = false;
  bool get isFirebaseConnected => _isFirebaseConnected;

  @visibleForTesting
  void resetForTesting() {
    _initFuture = null;
    _isFirebaseConnected = false;
  }

  final StreamController<PushNotificationEvent> _pushStreamController =
      StreamController<PushNotificationEvent>.broadcast();

  Stream<PushNotificationEvent> get pushStream => _pushStreamController.stream;

  Future<void> initialize() {
    return _initFuture ??= _performInitialize();
  }

  bool _hasValidFirebaseOptions() {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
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

  Future<void> _performInitialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        if (_hasValidFirebaseOptions()) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
          _isFirebaseConnected = true;
        } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          // Mendukung jika pengguna menaruh android/app/google-services.json
          // tanpa menjalankan ulang `flutterfire configure`.
          await Firebase.initializeApp();
          _isFirebaseConnected = true;
        } else {
          _isFirebaseConnected = false;
          debugPrint(
            'FoodView: Kredensial Firebase belum diisi di firebase_options.dart. '
            'Berjalan dalam Mode Hybrid Local Auth (SharedPreferences).',
          );
        }
      } else {
        _isFirebaseConnected = true;
      }

      if (_isFirebaseConnected) {
        await _setupMessagingSafely();
      }
    } catch (e) {
      _isFirebaseConnected = false;
      debugPrint(
        'FoodView berjalan dalam Mode Hybrid Local Auth (Firebase fallback aktif): $e',
      );
    }
  }

  Future<void> _setupMessagingSafely() async {
    try {
      await LocalNotificationService.instance.initialize();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        final title = notif?.title ??
            (message.data['title']?.toString() ?? 'FoodView');
        final body = notif?.body ??
            (message.data['body']?.toString() ??
                'Anda memiliki notifikasi baru.');
        final targetScreen = message.data['targetScreen']?.toString();
        final restaurantId = message.data['restaurantId']?.toString();

        _pushStreamController.add(
          PushNotificationEvent(
            title: title,
            body: body,
            targetScreen: targetScreen,
            restaurantId: restaurantId,
          ),
        );

        LocalNotificationService.instance.showOwnerReviewNotification(
          id: message.hashCode,
          title: title,
          body: body,
          payload: targetScreen ?? 'owner_notifications',
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessageTap);

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleRemoteMessageTap(initialMessage);
      }
    } catch (e) {
      debugPrint('FCM tidak aktif pada platform ini: $e');
    }
  }

  void _handleRemoteMessageTap(RemoteMessage message) {
    final notif = message.notification;
    _pushStreamController.add(
      PushNotificationEvent(
        title: notif?.title ?? (message.data['title']?.toString() ?? 'FoodView'),
        body: notif?.body ?? (message.data['body']?.toString() ?? ''),
        targetScreen:
            message.data['targetScreen']?.toString() ?? 'owner_notifications',
        restaurantId: message.data['restaurantId']?.toString(),
      ),
    );
  }

  StreamSubscription<String>? _tokenRefreshSub;

  /// Menyimpan FCM token perangkat pemilik restoran ke `owners/{ownerUid}`
  /// agar siap menerima push notification lintas perangkat.
  Future<void> syncOwnerFcmToken({
    required String ownerUid,
    required String restaurantId,
  }) async {
    if (!_isFirebaseConnected || ownerUid.isEmpty) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('owners')
            .doc(ownerUid)
            .set({
          'restaurantId': restaurantId,
          'fcmTokens': FieldValue.arrayUnion([token]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
        if (!_isFirebaseConnected || newToken.isEmpty) return;
        try {
          await FirebaseFirestore.instance
              .collection('owners')
              .doc(ownerUid)
              .set({
            'fcmTokens': FieldValue.arrayUnion([newToken]),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('Gagal menyinkronkan FCM token pemilik: $e');
    }
  }

  /// Menghapus FCM token perangkat saat pemilik logout.
  Future<void> clearOwnerFcmToken(String ownerUid) async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    if (!_isFirebaseConnected || ownerUid.isEmpty) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('owners')
            .doc(ownerUid)
            .set({
          'fcmTokens': FieldValue.arrayRemove([token]),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _readLocalAccounts(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(_localAccountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return {};
  }

  Future<void> _saveActiveSession(AuthAccountProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeSessionKey, jsonEncode(profile.toJson()));
    } catch (_) {}
  }

  Future<void> _clearActiveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeSessionKey);
    } catch (_) {}
  }

  String _rememberedEmailKeyForRole(String role) =>
      role == 'owner' ? _rememberedOwnerEmailKey : _rememberedUserEmailKey;

  /// Mengambil email tersimpan (Remember Me) untuk role tertentu (`'user'` / `'owner'`).
  Future<String?> getRememberedEmail({required String role}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_rememberedEmailKeyForRole(role))?.trim();
      if (email == null || email.isEmpty) return null;
      return email;
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan atau menghapus email Remember Me (hanya email, kata sandi tetap diisi manual).
  Future<void> saveRememberedEmail({
    required String role,
    required String email,
    required bool remember,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _rememberedEmailKeyForRole(role);
      final normalized = email.trim().toLowerCase();
      if (remember && normalized.isNotEmpty) {
        await prefs.setString(key, normalized);
      } else {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  /// Memulihkan sesi login terakhir (Firebase Auth atau sesi lokal SharedPreferences)
  Future<AuthAccountProfile?> restoreSession() async {
    await initialize();

    if (_isFirebaseConnected) {
      try {
        var fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser == null && kIsWeb) {
          fbUser = await FirebaseAuth.instance
              .authStateChanges()
              .first
              .timeout(const Duration(seconds: 2));
        }
        if (fbUser != null) {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(fbUser.uid)
              .get();
          if (doc.exists && doc.data() != null) {
            final profile = AuthAccountProfile.fromJson({
              ...doc.data()!,
              'uid': fbUser.uid,
              'email': fbUser.email ?? doc.data()!['email'] ?? '',
            });
            await _saveActiveSession(profile);
            return profile;
          }
          final fallbackProfile = AuthAccountProfile(
            uid: fbUser.uid,
            email: fbUser.email ?? '',
            role: 'user',
            name: fbUser.displayName ?? (fbUser.email?.split('@').first ?? ''),
            username: fbUser.email == null || fbUser.email!.isEmpty
                ? ''
                : '@${fbUser.email!.split('@').first}',
          );
          await _saveActiveSession(fallbackProfile);
          return fallbackProfile;
        }
      } catch (e) {
        debugPrint('Gagal memulihkan sesi Firebase: $e');
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_activeSessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return AuthAccountProfile.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Login dengan Email & Kata Sandi (Firebase Auth + Hybrid Local Fallback)
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    await initialize();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();

    if (normalizedEmail.isEmpty || trimmedPassword.isEmpty) {
      return AuthResult.failure('Email dan kata sandi wajib diisi.');
    }

    if (_isFirebaseConnected) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: trimmedPassword,
        );
        final fbUser = cred.user;
        if (fbUser == null) {
          return AuthResult.failure('Gagal mendapatkan data akun dari Firebase.');
        }

        AuthAccountProfile profile;
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(fbUser.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          profile = AuthAccountProfile.fromJson({
            ...doc.data()!,
            'uid': fbUser.uid,
            'email': fbUser.email ?? normalizedEmail,
          });
        } else {
          final defaultName = fbUser.displayName?.trim().isNotEmpty == true
              ? fbUser.displayName!.trim()
              : normalizedEmail.split('@').first;
          profile = AuthAccountProfile(
            uid: fbUser.uid,
            email: fbUser.email ?? normalizedEmail,
            role: expectedRole,
            name: defaultName,
            username: '@${normalizedEmail.split('@').first}',
            restaurantId:
                expectedRole == 'owner' ? 'r_owner_${fbUser.uid}' : '',
            restaurantName:
                expectedRole == 'owner' ? 'Restoran $defaultName' : '',
          );
        }

        if (profile.role != expectedRole) {
          await FirebaseAuth.instance.signOut();
          return AuthResult.failure(
            profile.role == 'owner'
                ? 'Akun ini terdaftar sebagai Pemilik Usaha. Silakan masuk melalui halaman Pemilik Usaha.'
                : 'Akun ini terdaftar sebagai Pengguna. Silakan masuk melalui halaman Pengguna.',
          );
        }

        await _saveActiveSession(profile);
        return AuthResult.success(profile, isFirebaseAuth: true);
      } on FirebaseAuthException catch (e) {
        return AuthResult.failure(_mapFirebaseAuthError(e));
      } catch (e) {
        return AuthResult.failure('Terjadi kesalahan saat masuk: $e');
      }
    }

    // Hybrid Local Fallback Auth (SharedPreferences)
    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _readLocalAccounts(prefs);
      final record = accounts[normalizedEmail];

      if (record == null || record is! Map<String, dynamic>) {
        return AuthResult.failure(
          'Email belum terdaftar. Silakan buat akun terlebih dahulu.',
        );
      }

      final storedPassword = (record['password'] ?? '').toString();
      final isLegacyPlainMatch = !PasswordHasher.isHashed(storedPassword) &&
          storedPassword == trimmedPassword;
      if (!PasswordHasher.verify(trimmedPassword, storedPassword) &&
          !isLegacyPlainMatch) {
        return AuthResult.failure(
          'Kata sandi salah. Silakan periksa kembali kata sandi Anda.',
        );
      }

      if (isLegacyPlainMatch) {
        record['password'] = PasswordHasher.hash(trimmedPassword);
        accounts[normalizedEmail] = record;
        await prefs.setString(_localAccountsKey, jsonEncode(accounts));
      }

      final profileJson = record['profile'];
      if (profileJson is! Map<String, dynamic>) {
        return AuthResult.failure('Data profil akun lokal rusak.');
      }

      final profile = AuthAccountProfile.fromJson(profileJson);
      if (profile.role != expectedRole) {
        return AuthResult.failure(
          profile.role == 'owner'
              ? 'Akun ini terdaftar sebagai Pemilik Usaha. Silakan masuk melalui halaman Pemilik Usaha.'
              : 'Akun ini terdaftar sebagai Pengguna. Silakan masuk melalui halaman Pengguna.',
        );
      }

      await _saveActiveSession(profile);
      return AuthResult.success(profile, isFirebaseAuth: false);
    } catch (e) {
      return AuthResult.failure('Gagal memproses login lokal: $e');
    }
  }

  /// Registrasi akun USER baru (Firebase Auth + Firestore / Hybrid Local Fallback)
  Future<AuthResult> registerUserWithEmail({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    await initialize();
    final normalizedEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final cleanHandle = username.trim().startsWith('@')
        ? username.trim()
        : '@${username.trim()}';
    final trimmedPassword = password.trim();

    if (_isFirebaseConnected) {
      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: trimmedPassword,
        );
        final fbUser = cred.user;
        if (fbUser == null) {
          return AuthResult.failure('Gagal membuat akun di Firebase.');
        }

        await fbUser.updateDisplayName(cleanName);

        final profile = AuthAccountProfile(
          uid: fbUser.uid,
          email: normalizedEmail,
          role: 'user',
          name: cleanName,
          username: cleanHandle,
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(fbUser.uid)
            .set({
          ...profile.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        await _saveActiveSession(profile);
        return AuthResult.success(profile, isFirebaseAuth: true);
      } on FirebaseAuthException catch (e) {
        return AuthResult.failure(_mapFirebaseAuthError(e));
      } catch (e) {
        return AuthResult.failure('Gagal membuat akun: $e');
      }
    }

    // Hybrid Local Fallback Auth (SharedPreferences)
    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _readLocalAccounts(prefs);
      if (accounts.containsKey(normalizedEmail)) {
        return AuthResult.failure(
          'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
        );
      }

      final profile = AuthAccountProfile(
        uid: 'local_user_${DateTime.now().millisecondsSinceEpoch}',
        email: normalizedEmail,
        role: 'user',
        name: cleanName,
        username: cleanHandle,
      );

      accounts[normalizedEmail] = {
        'password': PasswordHasher.hash(trimmedPassword),
        'profile': profile.toJson(),
      };
      await prefs.setString(_localAccountsKey, jsonEncode(accounts));
      await _saveActiveSession(profile);
      return AuthResult.success(profile, isFirebaseAuth: false);
    } catch (e) {
      return AuthResult.failure('Gagal menyimpan akun baru: $e');
    }
  }

  /// Registrasi akun PEMILIK RESTORAN baru (Firebase Auth + Firestore / Hybrid Local Fallback)
  Future<AuthResult> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String restaurantName,
    required String restaurantAddress,
    required String legalFileName,
  }) async {
    await initialize();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();

    if (_isFirebaseConnected) {
      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: trimmedPassword,
        );
        final fbUser = cred.user;
        if (fbUser == null) {
          return AuthResult.failure('Gagal membuat akun pemilik di Firebase.');
        }

        await fbUser.updateDisplayName(fullName.trim());

        final profile = AuthAccountProfile(
          uid: fbUser.uid,
          email: normalizedEmail,
          role: 'owner',
          name: fullName.trim(),
          phone: phone.trim(),
          restaurantId: 'r_owner_${fbUser.uid}',
          restaurantName: restaurantName.trim(),
          restaurantAddress: restaurantAddress.trim(),
          legalFileName: legalFileName.trim(),
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(fbUser.uid)
            .set({
          ...profile.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        await FirebaseFirestore.instance
            .collection('owners')
            .doc(fbUser.uid)
            .set({
          ...profile.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        await _saveActiveSession(profile);
        return AuthResult.success(profile, isFirebaseAuth: true);
      } on FirebaseAuthException catch (e) {
        return AuthResult.failure(_mapFirebaseAuthError(e));
      } catch (e) {
        return AuthResult.failure('Gagal membuat akun pemilik usaha: $e');
      }
    }

    // Hybrid Local Fallback Auth (SharedPreferences)
    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _readLocalAccounts(prefs);
      if (accounts.containsKey(normalizedEmail)) {
        return AuthResult.failure(
          'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
        );
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final profile = AuthAccountProfile(
        uid: 'local_owner_$nowMs',
        email: normalizedEmail,
        role: 'owner',
        name: fullName.trim(),
        phone: phone.trim(),
        restaurantId: 'r_owner_$nowMs',
        restaurantName: restaurantName.trim(),
        restaurantAddress: restaurantAddress.trim(),
        legalFileName: legalFileName.trim(),
      );

      accounts[normalizedEmail] = {
        'password': PasswordHasher.hash(trimmedPassword),
        'profile': profile.toJson(),
      };
      await prefs.setString(_localAccountsKey, jsonEncode(accounts));
      await _saveActiveSession(profile);
      return AuthResult.success(profile, isFirebaseAuth: false);
    } catch (e) {
      return AuthResult.failure('Gagal menyimpan akun pemilik usaha: $e');
    }
  }

  /// Keluar dari akun (Firebase Auth + hapus sesi lokal)
  Future<void> signOut() async {
    if (_isFirebaseConnected) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    await _clearActiveSession();
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
        return 'Email belum terdaftar. Silakan buat akun terlebih dahulu.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah. Silakan periksa kembali.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Coba lagi beberapa saat nanti.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Autentikasi gagal (${e.code}).';
    }
  }

  /// Trigger Push Notification (In-App Push Banner & optional OS Tray)
  void triggerPushNotification({
    required String title,
    required String body,
    String category = 'FoodView',
    String? targetScreen,
    String? restaurantId,
    String? comment,
  }) {
    _pushStreamController.add(
      PushNotificationEvent(
        title: title,
        body: body,
        category: category,
        targetScreen: targetScreen,
        restaurantId: restaurantId,
        comment: comment,
      ),
    );
  }

  /// Menormalisasi nama tempat/restoran agar pencocokan ulasan lintas sumber API
  /// (Overpass `osm_node_*`, Nominatim `nom_*`, Google Places `gp_*`, Foursquare,
  /// maupun entri pemilik `r_owner_*`) tetap konsisten di semua perangkat.
  static String normalizeVenueName(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  List<Map<String, dynamic>> _mapReviewDocs(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = <Map<String, dynamic>>[];
    for (final doc in docs) {
      final data = doc.data(
        const SnapshotOptions(
          serverTimestampBehavior: ServerTimestampBehavior.estimate,
        ),
      );
      final ts = data['createdAt'];
      final createdAtIso = ts is Timestamp
          ? ts.toDate().toIso8601String()
          : (ts?.toString() ?? '');
      list.add({
        'id': doc.id,
        ...data,
        'createdAt': createdAtIso,
      });
    }
    list.sort((a, b) {
      final ta = DateTime.tryParse((a['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final tb = DateTime.tryParse((b['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  /// Menyimpan ulasan baru ke Cloud Firestore (atau fallback SharedPreferences
  /// hanya bila Firebase belum terkonfigurasi) serta meneruskan notifikasi ke
  /// akun Pemilik Restoran terkait.
  Future<({bool savedLocally, bool syncedToCloud, String? firestoreId, String? errorMessage})>
      syncReviewToFirestore({
    required String targetId,
    required String userName,
    required String comment,
    required int stars,
    String? restaurantId,
    String targetType = 'restaurant',
    String? targetName,
    String? ownerUid,
    String? userId,
    String? userEmail,
    double? latitude,
    double? longitude,
  }) async {
    final resolvedRestaurantId = restaurantId ?? targetId;
    final cleanTargetName = (targetName ?? '').trim();
    final normalizedTargetName = normalizeVenueName(cleanTargetName);
    final nowIso = DateTime.now().toIso8601String();

    if (!_isFirebaseConnected) {
      // Mode Hybrid Local (offline / unit test tanpa kredensial Firebase)
      try {
        final prefs = await SharedPreferences.getInstance();
        final existingRaw = prefs.getString(_localReviewsKey);
        final existing = existingRaw != null && existingRaw.isNotEmpty
            ? (jsonDecode(existingRaw) as List<dynamic>)
                .whereType<Map<String, dynamic>>()
                .toList()
            : <Map<String, dynamic>>[];
        final localId = 'local_${DateTime.now().microsecondsSinceEpoch}';
        existing.insert(0, {
          'id': localId,
          'targetId': targetId,
          'restaurantId': resolvedRestaurantId,
          'targetType': targetType,
          'targetName': cleanTargetName,
          'normalizedTargetName': normalizedTargetName,
          'userId': userId ?? '',
          'userEmail': userEmail ?? '',
          'userName': userName,
          'comment': comment,
          'stars': stars,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          'createdAt': nowIso,
        });
        if (existing.length > 200) {
          existing.removeRange(200, existing.length);
        }
        await prefs.setString(_localReviewsKey, jsonEncode(existing));
        return (
          savedLocally: true,
          syncedToCloud: false,
          firestoreId: localId,
          errorMessage: null,
        );
      } catch (e) {
        return (
          savedLocally: false,
          syncedToCloud: false,
          firestoreId: null,
          errorMessage: e.toString(),
        );
      }
    }

    final currentFbUser = FirebaseAuth.instance.currentUser;
    final effectiveUserId = currentFbUser?.uid ?? (userId ?? '');
    final effectiveUserEmail = currentFbUser?.email ?? (userEmail ?? '');

    String? createdDocId;
    try {
      final payload = <String, dynamic>{
        'targetId': targetId,
        'restaurantId': resolvedRestaurantId,
        'targetType': targetType,
        'targetName': cleanTargetName,
        'normalizedTargetName': normalizedTargetName,
        'userId': effectiveUserId,
        'userEmail': effectiveUserEmail,
        'userName': userName,
        'comment': comment,
        'stars': stars,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'createdAt': FieldValue.serverTimestamp(),
      };
      final docRef =
          await FirebaseFirestore.instance.collection('reviews').add(payload);
      createdDocId = docRef.id;
    } on FirebaseException catch (e) {
      debugPrint('Gagal menyimpan review ke Firestore (${e.code}): ${e.message}');
      return (
        savedLocally: false,
        syncedToCloud: false,
        firestoreId: null,
        errorMessage: e.code == 'permission-denied'
            ? 'Akses ditolak oleh Firestore Security Rules (permission-denied).'
            : (e.message ?? 'Gagal menyimpan ulasan ke server (${e.code}).'),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan review ke Firestore: $e');
      return (
        savedLocally: false,
        syncedToCloud: false,
        firestoreId: null,
        errorMessage: 'Gagal menyimpan ulasan ke server: $e',
      );
    }

    // Pengiriman notifikasi pemilik dipisah agar kegagalan aturan/jaringan
    // pada koleksi owners tidak membatalkan status keberhasilan review utama.
    try {
      await _dispatchOwnerNotificationToFirestore(
        restaurantId: resolvedRestaurantId,
        ownerUid: ownerUid,
        targetName: cleanTargetName.isEmpty ? 'Restoran Anda' : cleanTargetName,
        targetType: targetType,
        userName: userName,
        userId: effectiveUserId,
        comment: comment,
        stars: stars,
      );
    } catch (e) {
      debugPrint('Gagal mengirim notifikasi ulasan ke pemilik: $e');
    }

    return (
      savedLocally: true,
      syncedToCloud: true,
      firestoreId: createdDocId,
      errorMessage: null,
    );
  }

  /// Memigrasikan ulasan lama yang sempat tersimpan hanya di SharedPreferences
  /// perangkat (akibat bug sebelumnya) milik pengguna aktif ke Cloud Firestore.
  Future<void> migratePendingLocalReviewsForUser(
    AuthAccountProfile profile,
  ) async {
    if (!_isFirebaseConnected) return;
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser == null || profile.name.trim().isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localReviewsKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      if (decoded.isEmpty) return;

      final remaining = <Map<String, dynamic>>[];
      var changed = false;

      for (final item in decoded) {
        final id = (item['id'] ?? '').toString();
        final itemUser = (item['userName'] ?? '').toString().trim();
        final targetId = (item['targetId'] ?? '').toString().trim();
        final comment = (item['comment'] ?? '').toString().trim();
        final stars = (item['stars'] as num?)?.toInt() ?? 5;

        if (id.startsWith('local_') &&
            itemUser == profile.name.trim() &&
            targetId.isNotEmpty &&
            comment.isNotEmpty) {
          final targetName = (item['targetName'] ?? '').toString().trim();
          try {
            await FirebaseFirestore.instance.collection('reviews').add({
              'targetId': targetId,
              'restaurantId':
                  (item['restaurantId'] ?? targetId).toString().trim(),
              'targetType':
                  (item['targetType'] ?? 'restaurant').toString().trim(),
              'targetName': targetName,
              'normalizedTargetName': normalizeVenueName(targetName),
              'userId': fbUser.uid,
              'userEmail': fbUser.email ?? profile.email,
              'userName': itemUser,
              'comment': comment,
              'stars': stars.clamp(1, 5),
              'createdAt': FieldValue.serverTimestamp(),
            });
            changed = true;
            continue;
          } catch (_) {
            remaining.add(item);
          }
        } else {
          remaining.add(item);
        }
      }

      if (changed) {
        if (remaining.isEmpty) {
          await prefs.remove(_localReviewsKey);
        } else {
          await prefs.setString(_localReviewsKey, jsonEncode(remaining));
        }
      }
    } catch (_) {}
  }

  /// Stream real-time seluruh ulasan dari Cloud Firestore agar setiap akun &
  /// perangkat langsung melihat ulasan pengguna lain tanpa perlu restart aplikasi.
  Stream<List<Map<String, dynamic>>> watchReviewsFromFirestore() {
    if (!_isFirebaseConnected) {
      return Stream.fromFuture(fetchReviewsFromFirestore());
    }
    return FirebaseFirestore.instance
        .collection('reviews')
        .limit(300)
        .snapshots()
        .map((snapshot) => _mapReviewDocs(snapshot.docs));
  }

  /// Mengambil daftar ulasan dari Cloud Firestore (atau fallback lokal SharedPreferences
  /// hanya saat Firebase tidak aktif).
  Future<List<Map<String, dynamic>>> fetchReviewsFromFirestore() async {
    if (_isFirebaseConnected) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('reviews')
            .limit(300)
            .get();
        return _mapReviewDocs(snapshot.docs);
      } catch (e) {
        debugPrint('Gagal mengambil review dari Firestore: $e');
        return const [];
      }
    }

    final local = <Map<String, dynamic>>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localReviewsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        local.addAll(decoded.whereType<Map<String, dynamic>>());
      }
    } catch (_) {}
    return local;
  }

  Future<void> _dispatchOwnerNotificationToFirestore({
    required String restaurantId,
    required String targetName,
    required String targetType,
    required String userName,
    required String comment,
    required int stars,
    String? ownerUid,
    String? userId,
  }) async {
    final db = FirebaseFirestore.instance;
    final payload = {
      'restaurantId': restaurantId,
      'menuName': targetName,
      'targetType': targetType,
      'userName': userName,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
      'comment': comment,
      'stars': stars,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    final targetOwnerIds = <String>{};
    if (ownerUid != null && ownerUid.isNotEmpty) {
      targetOwnerIds.add(ownerUid);
    }

    if (restaurantId.isNotEmpty) {
      final ownersSnap = await db
          .collection('owners')
          .where('restaurantId', isEqualTo: restaurantId)
          .get();
      for (final doc in ownersSnap.docs) {
        targetOwnerIds.add(doc.id);
      }
      // Dukungan pola ID `r_owner_<uid>` jika query belum menemukan dokumen.
      if (targetOwnerIds.isEmpty && restaurantId.startsWith('r_owner_')) {
        targetOwnerIds.add(restaurantId.substring('r_owner_'.length));
      }
    }

    for (final uid in targetOwnerIds) {
      await db
          .collection('owners')
          .doc(uid)
          .collection('notifications')
          .add(payload);
    }
  }

  /// Stream real-time notifikasi pemilik restoran dari Cloud Firestore.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchOwnerNotifications(
    String ownerUid,
  ) {
    return FirebaseFirestore.instance
        .collection('owners')
        .doc(ownerUid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  /// Menandai notifikasi pemilik sebagai sudah dibaca di Firestore.
  Future<void> markOwnerNotificationRead({
    required String ownerUid,
    required String notificationId,
  }) async {
    if (!_isFirebaseConnected || ownerUid.isEmpty || notificationId.isEmpty) {
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('owners')
          .doc(ownerUid)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (_) {}
  }

  Future<Map<String, Map<String, dynamic>>> _readLocalCollectionMap(
    String storageKey,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final result = <String, Map<String, dynamic>>{};
        for (final entry in decoded.entries) {
          if (entry.value is Map) {
            result[entry.key.toString()] =
                Map<String, dynamic>.from(entry.value as Map);
          }
        }
        return result;
      }
    } catch (_) {}
    return {};
  }

  Future<void> _writeLocalCollectionMap(
    String storageKey,
    Map<String, Map<String, dynamic>> data,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, jsonEncode(data));
    } catch (_) {}
  }

  /// Menyimpan menu baru/perubahan menu pemilik restoran ke penyimpanan lokal & Cloud Firestore.
  Future<void> syncMenuToFirestore({
    String? menuId,
    String restaurantId = '',
    String restaurantName = '',
    String restaurantAddress = '',
    required String name,
    required String price,
    required String description,
    String? networkImageUrl,
    String fileName = '',
  }) async {
    final resolvedId = (menuId != null && menuId.isNotEmpty)
        ? menuId
        : 'm_${DateTime.now().millisecondsSinceEpoch}';
    final localPayload = <String, dynamic>{
      'id': resolvedId,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'restaurantAddress': restaurantAddress,
      'name': name,
      'price': price,
      'description': description,
      'imageUrl': networkImageUrl ?? '',
      'fileName': fileName,
    };

    final localMenus = await _readLocalCollectionMap(_localMenusKey);
    localMenus[resolvedId] = localPayload;
    await _writeLocalCollectionMap(_localMenusKey, localMenus);

    if (!_isFirebaseConnected) return;
    try {
      final ownerUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final firestoreData = <String, dynamic>{
        ...localPayload,
        if (ownerUid.isNotEmpty) 'ownerUid': ownerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance
          .collection('menus')
          .doc(resolvedId)
          .set(firestoreData, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Gagal menyimpan menu ke Firestore: $e');
    }
  }

  /// Mengambil seluruh entri menu dari penyimpanan lokal & Cloud Firestore.
  Future<List<Map<String, dynamic>>> fetchMenusFromFirestore() async {
    final merged = await _readLocalCollectionMap(_localMenusKey);

    if (_isFirebaseConnected) {
      try {
        final snapshot =
            await FirebaseFirestore.instance.collection('menus').get();
        for (final doc in snapshot.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data.removeWhere((_, value) => value is Timestamp);
          merged[doc.id] = {'id': doc.id, ...data};
        }
        await _writeLocalCollectionMap(_localMenusKey, merged);
      } catch (_) {}
    }

    return merged.values.toList();
  }

  /// Menghapus entri menu dari penyimpanan lokal & Cloud Firestore.
  Future<void> deleteMenuFromFirestore(String menuId) async {
    if (menuId.isEmpty) return;
    final localMenus = await _readLocalCollectionMap(_localMenusKey);
    if (localMenus.remove(menuId) != null) {
      await _writeLocalCollectionMap(_localMenusKey, localMenus);
    }

    if (!_isFirebaseConnected) return;
    try {
      await FirebaseFirestore.instance.collection('menus').doc(menuId).delete();
    } catch (_) {}
  }

  /// Menyimpan perubahan profil ke penyimpanan lokal dan Firestore bila aktif.
  Future<void> persistProfile(AuthAccountProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _readLocalAccounts(prefs);
      final existing = accounts[profile.email];
      if (existing is Map) {
        accounts[profile.email] = {
          ...Map<String, dynamic>.from(existing),
          'profile': profile.toJson(),
        };
        await prefs.setString(_localAccountsKey, jsonEncode(accounts));
      }
      await _saveActiveSession(profile);
    } catch (_) {}

    if (!_isFirebaseConnected) return;
    final data = {
      ...profile.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(profile.uid)
          .set(data, SetOptions(merge: true));
      if (profile.isOwner) {
        await FirebaseFirestore.instance
            .collection('owners')
            .doc(profile.uid)
            .set(data, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  /// Menyimpan entri restoran pemilik ke penyimpanan lokal & Firestore.
  /// Mengembalikan `true` jika berhasil disinkronkan ke Firestore.
  Future<bool> saveRestaurantToFirestore({
    required String restaurantId,
    required String ownerUid,
    required String name,
    required String category,
    required String address,
    required double latitude,
    required double longitude,
    required String hours,
    required String phone,
    required String description,
    required String imageUrl,
    String priceTag = '',
  }) async {
    final localPayload = <String, dynamic>{
      'id': restaurantId,
      'ownerUid': ownerUid,
      'name': name,
      'category': category,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'hours': hours,
      'phone': phone,
      'description': description,
      'imageUrl': imageUrl,
      'priceTag': priceTag,
    };

    final localRestos = await _readLocalCollectionMap(_localRestaurantsKey);
    localRestos[restaurantId] = localPayload;
    await _writeLocalCollectionMap(_localRestaurantsKey, localRestos);

    if (!_isFirebaseConnected) return false;
    try {
      final effectiveOwnerUid = ownerUid.isNotEmpty
          ? ownerUid
          : (FirebaseAuth.instance.currentUser?.uid ?? '');
      await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurantId)
          .set({
        ...localPayload,
        'ownerUid': effectiveOwnerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('Gagal menyimpan restoran ke Firestore: $e');
      return false;
    }
  }

  /// Mengambil seluruh entri restoran dari penyimpanan lokal & Firestore.
  Future<List<Map<String, dynamic>>> fetchRestaurantsFromFirestore() async {
    final merged = await _readLocalCollectionMap(_localRestaurantsKey);

    if (_isFirebaseConnected) {
      try {
        final snapshot =
            await FirebaseFirestore.instance.collection('restaurants').get();
        for (final doc in snapshot.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data.removeWhere((_, value) => value is Timestamp);
          merged[doc.id] = {'id': doc.id, ...data};
        }
        await _writeLocalCollectionMap(_localRestaurantsKey, merged);
      } catch (_) {}
    }

    return merged.values.toList();
  }
}
