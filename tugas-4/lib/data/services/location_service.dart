import 'dart:convert';
import 'dart:math' show sin, cos, atan2, sqrt, pi;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// Lokasi perkiraan dari alamat IP. Dipakai saat GPS tidak tersedia,
/// misalnya di desktop atau emulator tanpa layanan lokasi.
class IpLocationResult {
  final double latitude;
  final double longitude;
  final String areaName;

  const IpLocationResult({
    required this.latitude,
    required this.longitude,
    this.areaName = '',
  });
}

/// Service untuk mendapatkan lokasi GPS pengguna dan menghitung jarak
class LocationService {
  static final LocationService instance = LocationService._();
  LocationService._();

  final http.Client _client = http.Client();

  Position? _lastPosition;
  Position? get lastPosition => _lastPosition;

  /// Mengambil posisi GPS terakhir yang tersimpan di OS secara instan (tanpa menunggu GPS lock).
  Future<Position?> getLastKnownPosition() async {
    if (_lastPosition != null) return _lastPosition;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      _lastPosition = await Geolocator.getLastKnownPosition();
      return _lastPosition;
    } catch (_) {
      return _lastPosition;
    }
  }

  /// Meminta izin lokasi dan mendapatkan posisi saat ini.
  /// Mengembalikan `null` jika GPS tidak tersedia atau izin ditolak.
  Future<Position?> getCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      _lastPosition ??= await Geolocator.getLastKnownPosition();

      _lastPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return _lastPosition;
    } catch (_) {
      return _lastPosition;
    }
  }

  /// Mendapatkan lokasi perkiraan dari alamat IP (ipwho.is dengan fallback ipapi.co).
  /// Dipakai sebagai cadangan saat GPS tidak tersedia.
  Future<IpLocationResult?> getApproximateLocation() async {
    try {
      final response = await _client
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['success'] != false) {
          final latitude = (data['latitude'] as num?)?.toDouble();
          final longitude = (data['longitude'] as num?)?.toDouble();
          if (latitude != null && longitude != null) {
            final city = (data['city'] as String?)?.trim() ?? '';
            final region = (data['region'] as String?)?.trim() ?? '';
            final areaName =
                city.isNotEmpty && region.isNotEmpty && city != region
                    ? '$city, $region'
                    : (city.isNotEmpty ? city : region);
            return IpLocationResult(
              latitude: latitude,
              longitude: longitude,
              areaName: areaName,
            );
          }
        }
      }
    } catch (_) {}

    try {
      final response = await _client
          .get(
            Uri.parse('https://ipapi.co/json/'),
            headers: const {'User-Agent': 'FoodViewMobileApp/1.0'},
          )
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final latitude = (data['latitude'] as num?)?.toDouble();
        final longitude = (data['longitude'] as num?)?.toDouble();
        if (latitude != null && longitude != null) {
          final city = (data['city'] as String?)?.trim() ?? '';
          final region = (data['region'] as String?)?.trim() ?? '';
          final areaName =
              city.isNotEmpty && region.isNotEmpty && city != region
                  ? '$city, $region'
                  : (city.isNotEmpty ? city : region);
          return IpLocationResult(
            latitude: latitude,
            longitude: longitude,
            areaName: areaName,
          );
        }
      }
    } catch (_) {}

    return null;
  }

  /// Menghitung jarak antara 2 titik koordinat (Haversine formula) dalam meter
  static double calculateDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0; // meter
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180);

  /// Format jarak ke string yang user-friendly
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Menentukan tag jarak untuk filter
  static String distanceTag(double meters) {
    if (meters < 1000) return '<1 km';
    if (meters < 2000) return '1-2 km';
    if (meters < 5000) return '2-5 km';
    return '>5 km';
  }
}
