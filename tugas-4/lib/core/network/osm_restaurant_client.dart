import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../data/services/location_service.dart';

/// Restoran yang ditemukan dari OpenStreetMap (Overpass / Nominatim).
class OsmRestaurant {
  final String id;
  final String name;
  final String address;
  final String category;
  final String hours;
  final String phone;
  final String imageUrl;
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
    this.imageUrl = '',
  });
}

/// Client OpenStreetMap Overpass API + Nominatim viewbox fallback untuk mencari
/// restoran terdekat berdasarkan koordinat pengguna dengan latensi rendah.
class OsmRestaurantClient {
  final http.Client _client;

  OsmRestaurantClient({http.Client? client})
      : _client = client ?? http.Client();

  static const List<String> _endpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  static const String _amenities =
      'restaurant|cafe|fast_food|food_court';

  /// Mencari restoran, kafe, dan tempat makan di sekitar koordinat pengguna,
  /// lalu mengurutkannya dari jarak terdekat menggunakan rumus Haversine.
  Future<List<OsmRestaurant>> searchNearby({
    required double latitude,
    required double longitude,
    int radiusMeters = 2000,
    int limit = 30,
  }) async {
    // 1. Cari di radius dekat (default 2 km) secara paralel ke seluruh mirror
    var results = await _queryOverpassRace(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      limit: limit * 2,
    );

    // 2. Jika area sepi (< 8 restoran), perluas radius ke 5 km
    if (results.length < 8 && radiusMeters < 5000) {
      final wider = await _queryOverpassRace(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: 5000,
        limit: limit * 2,
      );
      if (wider.length > results.length) {
        results = wider;
      }
    }

    // 3. Fallback Nominatim viewbox jika semua mirror Overpass gagal / rate-limit
    if (results.isEmpty) {
      results = await _fallbackNominatimNearby(
        latitude: latitude,
        longitude: longitude,
        limit: limit,
      );
    }

    if (results.isEmpty) return const [];

    // 4. Urutkan mutlak berdasarkan jarak koordinat Haversine terdekat
    final sorted = List<OsmRestaurant>.from(results)
      ..sort((a, b) {
        final da = LocationService.calculateDistanceMeters(
          latitude,
          longitude,
          a.latitude,
          a.longitude,
        );
        final db = LocationService.calculateDistanceMeters(
          latitude,
          longitude,
          b.latitude,
          b.longitude,
        );
        return da.compareTo(db);
      });

    return sorted.take(limit).toList();
  }

  /// Menjalankan query Overpass ke semua mirror secara paralel dan mengambil
  /// hasil pertama yang berhasil (memangkas latensi dari ~40s menjadi ~1-3s).
  Future<List<OsmRestaurant>> _queryOverpassRace({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    required int limit,
  }) async {
    final query = '''
[out:json][timeout:10];
(
  node["amenity"~"^($_amenities)\$"]["name"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"~"^($_amenities)\$"]["name"](around:$radiusMeters,$latitude,$longitude);
);
out center tags $limit;
''';

    final completer = Completer<List<OsmRestaurant>>();
    var remaining = _endpoints.length;

    for (final endpoint in _endpoints) {
      _querySingleMirror(endpoint, query).then((list) {
        if (!completer.isCompleted && list.isNotEmpty) {
          completer.complete(list);
          return;
        }
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(const []);
        }
      }).catchError((_) {
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(const []);
        }
      });
    }

    return completer.future;
  }

  Future<List<OsmRestaurant>> _querySingleMirror(
    String endpoint,
    String query,
  ) async {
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
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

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

        final rawImage = (tags['image'] as String?)?.trim() ?? '';
        final imageUrl =
            (rawImage.startsWith('http://') || rawImage.startsWith('https://'))
                ? rawImage
                : '';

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
            imageUrl: imageUrl,
            latitude: lat,
            longitude: lon,
          ),
        );
      }

      return restaurants;
    } catch (_) {
      return const [];
    }
  }

  /// Fallback cepat menggunakan Nominatim bounded viewbox di sekitar koordinat
  /// apabila semua endpoint Overpass sedang rate-limited atau lambat.
  Future<List<OsmRestaurant>> _fallbackNominatimNearby({
    required double latitude,
    required double longitude,
    int limit = 25,
  }) async {
    const delta = 0.035; // ~3.8 km
    final left = longitude - delta;
    final right = longitude + delta;
    final top = latitude + delta;
    final bottom = latitude - delta;

    final queries = ['restaurant', 'cafe'];
    final collected = <OsmRestaurant>[];
    final seen = <String>{};

    await Future.wait(
      queries.map((q) async {
        try {
          final uri = Uri.parse(
            'https://nominatim.openstreetmap.org/search'
            '?format=jsonv2'
            '&q=$q'
            '&bounded=1'
            '&viewbox=$left,$top,$right,$bottom'
            '&limit=$limit'
            '&addressdetails=1',
          );
          final response = await _client
              .get(
                uri,
                headers: const {'User-Agent': 'FoodViewMobileApp/1.0'},
              )
              .timeout(const Duration(seconds: 6));
          if (response.statusCode != 200) return;
          final list = json.decode(response.body) as List<dynamic>;
          for (final item in list.whereType<Map<String, dynamic>>()) {
            final lat = double.tryParse((item['lat'] ?? '').toString());
            final lon = double.tryParse((item['lon'] ?? '').toString());
            if (lat == null || lon == null) continue;

            final osmClass = (item['class'] as String?)?.trim() ?? '';
            if (osmClass == 'highway' || osmClass == 'boundary') continue;

            final rawName = (item['name'] as String?)?.trim() ?? '';
            final displayName =
                (item['display_name'] as String?)?.trim() ?? '';
            // Abaikan entri tanpa nama restoran asli (hindari nama jalan)
            if (rawName.isEmpty || _looksLikeStreetName(rawName)) continue;

            final name = rawName;
            if (!seen.add(name.toLowerCase())) continue;

            final type = (item['type'] as String?)?.trim() ?? '';
            final category = type == 'cafe' ? 'Cafe' : 'Restoran';

            collected.add(
              OsmRestaurant(
                id: 'nom_${item['place_id'] ?? name.hashCode}',
                name: name,
                address: displayName,
                category: category,
                latitude: lat,
                longitude: lon,
              ),
            );
          }
        } catch (_) {}
      }),
    );

    return collected;
  }

  static bool _looksLikeStreetName(String name) {
    final lower = name.trim().toLowerCase();
    return lower.startsWith('jalan ') ||
        lower.startsWith('jl. ') ||
        lower.startsWith('jl ') ||
        lower.startsWith('jln ') ||
        lower.startsWith('jln. ') ||
        lower.startsWith('gang ') ||
        lower.startsWith('gg. ') ||
        lower.startsWith('gg ') ||
        lower.startsWith('lorong ') ||
        lower.startsWith('lrg ') ||
        lower.startsWith('rt ') ||
        lower.startsWith('rw ');
  }
}
