import 'dart:convert';
import 'package:http/http.dart' as http;

/// Data model untuk tempat/venue dari Foursquare Places API v3
class FoursquareVenue {
  final String fsqId;
  final String name;
  final String formattedAddress;
  final String categoryName;
  final double latitude;
  final double longitude;
  final double rating;
  final int distanceMeters;
  final String? hours;
  final String? photoUrl;

  const FoursquareVenue({
    required this.fsqId,
    required this.name,
    required this.formattedAddress,
    required this.categoryName,
    required this.latitude,
    required this.longitude,
    this.rating = 0,
    this.distanceMeters = 0,
    this.hours,
    this.photoUrl,
  });

  factory FoursquareVenue.fromJson(Map<String, dynamic> json) {
    final location = (json['location'] as Map<String, dynamic>?) ?? {};
    final geocodes = (json['geocodes'] as Map<String, dynamic>?) ?? {};
    final mainGeo = (geocodes['main'] as Map<String, dynamic>?) ?? {};
    final categories = (json['categories'] as List<dynamic>?) ?? [];
    final firstCat = categories.isNotEmpty && categories.first is Map
        ? (categories.first['name'] as String? ?? '')
        : '';

    return FoursquareVenue(
      fsqId: (json['fsq_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      formattedAddress: (location['formatted_address'] as String?) ?? '',
      categoryName: firstCat,
      latitude: (mainGeo['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (mainGeo['longitude'] as num?)?.toDouble() ?? 0,
      distanceMeters: (json['distance'] as num?)?.toInt() ?? 0,
    );
  }

  bool get hasValidCoordinates =>
      latitude >= -90 && latitude <= 90 && (latitude != 0 || longitude != 0);
}

/// Client HTTP untuk Foursquare Places API v3.
/// Tanpa API key atau saat API gagal, client mengembalikan daftar kosong.
class FoursquareClient {
  final http.Client _client;
  final String? _apiKey;

  FoursquareClient({http.Client? client, String? apiKey})
      : _client = client ?? http.Client(),
        _apiKey = apiKey ??
            const String.fromEnvironment('FOURSQUARE_API_KEY');

  /// Mencari venue/restoran nyata di sekitar Makassar atau kota target.
  /// Jika [latitude] dan [longitude] diberikan, pencarian menggunakan koordinat GPS pengguna.
  Future<List<FoursquareVenue>> searchVenues({
    String query = 'restaurant',
    String near = 'Makassar, Indonesia',
    double? latitude,
    double? longitude,
    int limit = 10,
  }) async {
    final apiKey = _apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      return const [];
    }

    try {
      final locationParam = (latitude != null && longitude != null)
          ? '&ll=$latitude,$longitude'
          : '&near=${Uri.encodeComponent(near)}';
      final uri = Uri.parse(
        'https://api.foursquare.com/v3/places/search'
        '?query=${Uri.encodeComponent(query)}'
        '$locationParam'
        '&limit=$limit',
      );

      final response = await _client.get(
        uri,
        headers: {
          'Authorization': apiKey,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

      final data = json.decode(response.body) as Map<String, dynamic>;
      final results = (data['results'] as List<dynamic>?) ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(FoursquareVenue.fromJson)
          .where((v) => v.name.isNotEmpty && v.hasValidCoordinates)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
