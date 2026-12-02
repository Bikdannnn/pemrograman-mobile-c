import 'dart:convert';
import 'package:http/http.dart' as http;

/// Model hasil tempat/restoran nyata dari Google Places API (New).
class GooglePlaceVenue {
  final String id;
  final String name;
  final String formattedAddress;
  final String categoryName;
  final double latitude;
  final double longitude;
  final double rating;
  final int userRatingCount;
  final String hours;
  final String phone;
  final String priceTag;
  final String photoUrl;

  const GooglePlaceVenue({
    required this.id,
    required this.name,
    required this.formattedAddress,
    required this.categoryName,
    required this.latitude,
    required this.longitude,
    this.rating = 0,
    this.userRatingCount = 0,
    this.hours = '',
    this.phone = '',
    this.priceTag = '',
    this.photoUrl = '',
  });

  bool get hasValidCoordinates =>
      latitude >= -90 && latitude <= 90 && (latitude != 0 || longitude != 0);
}

/// Client HTTP untuk Google Places API (New) — `places:searchNearby`.
/// Membaca API key secara aman melalui `--dart-define=GOOGLE_PLACES_API_KEY=...`.
/// Tanpa API key, otomatis mengembalikan daftar kosong agar fallback OSM tetap aktif.
class GooglePlacesClient {
  final http.Client _client;
  final String _apiKey;

  GooglePlacesClient({http.Client? client, String? apiKey})
      : _client = client ?? http.Client(),
        _apiKey = apiKey ??
            const String.fromEnvironment('GOOGLE_PLACES_API_KEY');

  bool get isConfigured => _apiKey.trim().isNotEmpty;

  static const String _fieldMask =
      'places.id,'
      'places.displayName,'
      'places.formattedAddress,'
      'places.location,'
      'places.primaryTypeDisplayName,'
      'places.rating,'
      'places.userRatingCount,'
      'places.regularOpeningHours,'
      'places.nationalPhoneNumber,'
      'places.priceLevel,'
      'places.photos';

  /// Mencari restoran/kafe terdekat berdasarkan koordinat pengguna dengan
  /// foto asli Google Maps, rating, jam buka, dan kisaran harga.
  Future<List<GooglePlaceVenue>> searchNearby({
    required double latitude,
    required double longitude,
    double radiusMeters = 5000.0,
    int maxResultCount = 20,
  }) async {
    if (!isConfigured) return const [];

    try {
      final uri = Uri.parse(
        'https://places.googleapis.com/v1/places:searchNearby',
      );
      final body = jsonEncode({
        'includedTypes': ['restaurant', 'cafe', 'bakery', 'meal_takeaway'],
        'maxResultCount': maxResultCount.clamp(1, 20),
        'languageCode': 'id',
        'rankPreference': 'DISTANCE',
        'locationRestriction': {
          'circle': {
            'center': {
              'latitude': latitude,
              'longitude': longitude,
            },
            'radius': radiusMeters,
          },
        },
      });

      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': _apiKey,
              'X-Goog-FieldMask': _fieldMask,
            },
            body: body,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final places = (decoded['places'] as List<dynamic>?) ?? const [];
      final results = <GooglePlaceVenue>[];

      for (final item in places.whereType<Map<String, dynamic>>()) {
        final displayNameMap =
            (item['displayName'] as Map<String, dynamic>?) ?? const {};
        final name = (displayNameMap['text'] as String?)?.trim() ?? '';
        if (name.isEmpty) continue;

        final locMap = (item['location'] as Map<String, dynamic>?) ?? const {};
        final lat = (locMap['latitude'] as num?)?.toDouble();
        final lon = (locMap['longitude'] as num?)?.toDouble();
        if (lat == null || lon == null) continue;

        final primaryTypeMap =
            (item['primaryTypeDisplayName'] as Map<String, dynamic>?) ??
                const {};
        final category =
            (primaryTypeMap['text'] as String?)?.trim() ?? 'Restoran';

        final address = (item['formattedAddress'] as String?)?.trim() ?? '';
        final rating = (item['rating'] as num?)?.toDouble() ?? 0.0;
        final ratingCount = (item['userRatingCount'] as num?)?.toInt() ?? 0;
        final phone = (item['nationalPhoneNumber'] as String?)?.trim() ?? '';

        // Ambil jam buka hari ini jika tersedia
        String hours = '';
        final openingHours =
            item['regularOpeningHours'] as Map<String, dynamic>?;
        final weekdayDescriptions =
            (openingHours?['weekdayDescriptions'] as List<dynamic>?) ??
                const [];
        if (weekdayDescriptions.isNotEmpty) {
          final todayIndex = (DateTime.now().weekday - 1)
              .clamp(0, weekdayDescriptions.length - 1);
          final todayLine = weekdayDescriptions[todayIndex].toString();
          final colonIdx = todayLine.indexOf(':');
          hours = colonIdx >= 0
              ? todayLine.substring(colonIdx + 1).trim()
              : todayLine.trim();
        }

        // Ambil foto asli pertama dari Google Places Photos
        String photoUrl = '';
        final photos = (item['photos'] as List<dynamic>?) ?? const [];
        if (photos.isNotEmpty && photos.first is Map<String, dynamic>) {
          final photoName =
              ((photos.first as Map<String, dynamic>)['name'] as String?)
                      ?.trim() ??
                  '';
          if (photoName.isNotEmpty) {
            photoUrl =
                'https://places.googleapis.com/v1/$photoName/media'
                '?maxHeightPx=600&maxWidthPx=800&key=$_apiKey';
          }
        }

        final priceTag = _mapPriceLevel(item['priceLevel'] as String?);

        final venue = GooglePlaceVenue(
          id: 'gp_${item['id'] ?? name.hashCode}',
          name: name,
          formattedAddress: address,
          categoryName: category,
          latitude: lat,
          longitude: lon,
          rating: rating,
          userRatingCount: ratingCount,
          hours: hours,
          phone: phone,
          priceTag: priceTag,
          photoUrl: photoUrl,
        );

        if (venue.hasValidCoordinates) {
          results.add(venue);
        }
      }

      return results;
    } catch (_) {
      return const [];
    }
  }

  String _mapPriceLevel(String? level) {
    return switch (level) {
      'PRICE_LEVEL_FREE' || 'PRICE_LEVEL_INEXPENSIVE' => '<Rp25.000',
      'PRICE_LEVEL_MODERATE' => 'Rp25.000 - Rp100.000',
      'PRICE_LEVEL_EXPENSIVE' ||
      'PRICE_LEVEL_VERY_EXPENSIVE' =>
        '>Rp100.000',
      _ => '',
    };
  }
}
