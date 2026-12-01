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

/// Model Event Push Notification (In-App & Firebase Cloud Messaging)
class PushNotificationEvent {
  final String title;
  final String body;
  final String category;
  final DateTime timestamp;

  PushNotificationEvent({
    required this.title,
    required this.body,
    this.category = 'FoodView',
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
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          _pushStreamController.add(
            PushNotificationEvent(
              title: notif.title ?? 'FoodView',
              body: notif.body ?? 'Anda memiliki notifikasi baru.',
            ),
          );
        }
      });
    } catch (e) {
      debugPrint('FCM tidak aktif pada platform ini: $e');
    }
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
        final fbUser = FirebaseAuth.instance.currentUser;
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

  /// Trigger Push Notification (baik melalui FCM maupun In-App Push Banner)
  void triggerPushNotification({
    required String title,
    required String body,
    String category = 'FoodView',
  }) {
    _pushStreamController.add(
      PushNotificationEvent(
        title: title,
        body: body,
        category: category,
      ),
    );
  }

  /// Menyimpan ulasan baru ke Cloud Firestore jika terkoneksi
  Future<void> syncReviewToFirestore({
    required String targetId,
    required String userName,
    required String comment,
    required int stars,
  }) async {
    if (!_isFirebaseConnected) return;
    try {
      await FirebaseFirestore.instance.collection('reviews').add({
        'targetId': targetId,
        'userName': userName,
        'comment': comment,
        'stars': stars,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Menyimpan menu baru pemilik restoran ke Cloud Firestore jika terkoneksi
  Future<void> syncMenuToFirestore({
    required String name,
    required String price,
    required String description,
  }) async {
    if (!_isFirebaseConnected) return;
    try {
      await FirebaseFirestore.instance.collection('menus').add({
        'name': name,
        'price': price,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
      });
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

  /// Menyimpan entri restoran pemilik ke Firestore.
  /// Mengembalikan `false` jika Firebase belum terhubung atau penyimpanan gagal.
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
  }) async {
    if (!_isFirebaseConnected) return false;
    try {
      await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurantId)
          .set({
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
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Mengambil seluruh entri restoran dari Firestore.
  Future<List<Map<String, dynamic>>> fetchRestaurantsFromFirestore() async {
    if (!_isFirebaseConnected) return const [];
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('restaurants').get();
      return snapshot.docs
          .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
