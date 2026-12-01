import 'dart:convert';
import 'package:http/http.dart' as http;

/// Restoran yang ditemukan dari OpenStreetMap Overpass API.
class OsmRestaurant {
  final String id;
  final String name;
  final String address;
  final String category;
  final String hours;
  final String phone;
  final double latitude;
  final double longitude;

  const OsmRestaurant({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.category = '',
    this.hours = '',
    this.phone = '',
  });
}

/// Client OpenStreetMap Overpass API untuk mencari restoran di sekitar
/// koordinat pengguna. Tidak memerlukan API key.
class OsmRestaurantClient {
  final http.Client _client;

  OsmRestaurantClient({http.Client? client})
      : _client = client ?? http.Client();

  static const List<String> _endpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  static const String _amenities =
      'restaurant|cafe|fast_food|food_court';

  /// Mencari restoran, kafe, dan tempat makan dalam radius [radiusMeters].
  /// Mengembalikan daftar kosong jika semua endpoint gagal.
  Future<List<OsmRestaurant>> searchNearby({
    required double latitude,
    required double longitude,
    int radiusMeters = 6000,
    int limit = 40,
  }) async {
    final query = '''
[out:json][timeout:25];
(
  node["amenity"~"^($_amenities)\$"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"~"^($_amenities)\$"](around:$radiusMeters,$latitude,$longitude);
);
out center tags $limit;
''';

    for (final endpoint in _endpoints) {
      try {
        final response = await _client
            .post(
              Uri.parse(endpoint),
              headers: const {
                'Content-Type': 'application/x-www-form-urlencoded',
                'User-Agent': 'FoodViewMobileApp/1.0',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 20));

        if (response.statusCode != 200) continue;

        final decoded = json.decode(response.body) as Map<String, dynamic>;
        final elements = (decoded['elements'] as List<dynamic>?) ?? [];
        final restaurants = <OsmRestaurant>[];

        for (final element in elements.whereType<Map<String, dynamic>>()) {
          final tags = (element['tags'] as Map<String, dynamic>?) ?? {};
          final name = (tags['name'] as String?)?.trim() ?? '';
          if (name.isEmpty) continue;

          final center = element['center'] as Map<String, dynamic>?;
          final lat =
              (element['lat'] as num?)?.toDouble() ??
              (center?['lat'] as num?)?.toDouble();
          final lon =
              (element['lon'] as num?)?.toDouble() ??
              (center?['lon'] as num?)?.toDouble();
          if (lat == null || lon == null) continue;

          final street = (tags['addr:street'] as String?)?.trim() ?? '';
          final houseNumber =
              (tags['addr:housenumber'] as String?)?.trim() ?? '';
          final suburb = (tags['addr:suburb'] as String?)?.trim() ?? '';
          final city = (tags['addr:city'] as String?)?.trim() ?? '';
          final fullAddress = (tags['addr:full'] as String?)?.trim() ?? '';

          final addressParts = <String>[
            if (street.isNotEmpty) '$street $houseNumber'.trim(),
            if (suburb.isNotEmpty) suburb,
            if (city.isNotEmpty) city,
          ];
          final address = fullAddress.isNotEmpty
              ? fullAddress
              : addressParts.join(', ');

          final amenity = (tags['amenity'] as String?) ?? '';
          final cuisine = (tags['cuisine'] as String?)?.trim() ?? '';
          final category = cuisine.isNotEmpty
              ? cuisine.replaceAll(';', ', ')
              : switch (amenity) {
                  'cafe' => 'Cafe',
                  'fast_food' => 'Cepat Saji',
                  'food_court' => 'Food Court',
                  _ => 'Restoran',
                };

          restaurants.add(
            OsmRestaurant(
              id: 'osm_${element['type']}_${element['id']}',
              name: name,
              address: address,
              category: category,
              hours: (tags['opening_hours'] as String?)?.trim() ?? '',
              phone:
                  ((tags['phone'] ?? tags['contact:phone']) as String?)?.trim() ??
                  '',
              latitude: lat,
              longitude: lon,
            ),
          );
        }

        if (restaurants.isNotEmpty) return restaurants;
      } catch (_) {
        continue;
      }
    }

    return const [];
  }
}
