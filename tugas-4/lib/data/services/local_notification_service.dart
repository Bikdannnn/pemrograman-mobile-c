import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan OS System Tray Notification (`flutter_local_notifications`).
/// Digunakan untuk menampilkan notifikasi sistem di perangkat Pemilik Restoran
/// saat ada komentar/ulasan baru yang masuk secara real-time dari Firestore atau FCM.
class LocalNotificationService {
  static final LocalNotificationService instance = LocalNotificationService._();
  LocalNotificationService._();

  static const String ownerReviewChannelId = 'foodview_owner_reviews';
  static const String ownerReviewChannelName = 'Ulasan Restoran';
  static const String ownerReviewChannelDesc =
      'Notifikasi saat pelanggan memberikan komentar atau rating baru.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String?> _tapPayloadController =
      StreamController<String?>.broadcast();

  Stream<String?> get tapPayloadStream => _tapPayloadController.stream;

  bool _initialized = false;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const linuxSettings = LinuxInitializationSettings(
        defaultActionName: 'Buka Notifikasi',
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: linuxSettings,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          _tapPayloadController.add(response.payload);
        },
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            ownerReviewChannelId,
            ownerReviewChannelName,
            description: ownerReviewChannelDesc,
            importance: Importance.high,
          ),
        );
        await androidPlugin?.requestNotificationsPermission();
      }

      _initialized = true;
    } catch (e) {
      debugPrint('LocalNotificationService init skipped: $e');
    }
  }

  /// Menampilkan notifikasi sistem di tray perangkat pemilik restoran.
  Future<void> showOwnerReviewNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isSupportedPlatform) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    try {
      const androidDetails = AndroidNotificationDetails(
        ownerReviewChannelId,
        ownerReviewChannelName,
        channelDescription: ownerReviewChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const linuxDetails = LinuxNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
        linux: linuxDetails,
      );

      await _plugin.show(
        id,
        title,
        body,
        details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi sistem: $e');
    }
  }
}
