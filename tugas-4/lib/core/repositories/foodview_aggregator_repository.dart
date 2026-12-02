import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/location_service.dart';
import '../network/foursquare_client.dart';
import '../network/google_places_client.dart';
import '../network/meal_api_client.dart';
import '../network/osm_restaurant_client.dart';
import '../network/review_api_client.dart';
import '../network/wikimedia_food_image_client.dart';
import '../utils/price_range_helper.dart';
import '../../ui/view_models/foodview_ui_state.dart';

/// Aggregator Repository yang mengorkestrasikan beberapa provider API:
/// 1. Foursquare Places API (venue nyata, butuh API key)
/// 2. OpenStreetMap Overpass API + Nominatim fallback (restoran di sekitar koordinat)
/// 3. TheMealDB & DummyJSON Recipes (katalog hidangan, kalori, bahan)
/// 4. RandomUser.me API & DummyJSON Comments (ulasan)
class FoodViewAggregatorRepository {
  static const String _diskCacheKey = 'foodview_nearby_restaurants_cache_v2';

  final GooglePlacesClient googlePlacesClient;
  final FoursquareClient foursquareClient;
  final OsmRestaurantClient osmClient;
  final MealApiClient mealClient;
  final ReviewApiClient reviewClient;
  final WikimediaFoodImageClient wikimediaClient;

  // In-memory cache per koordinat (~110 m presisi) untuk performa tinggi
  String? _cachedCoordKey;
  List<RestaurantModel>? _cachedRestaurants;
  List<MenuModel>? _cachedMenus;
  List<ReviewModel>? _cachedReviews;

  FoodViewAggregatorRepository({
    GooglePlacesClient? googlePlacesClient,
    FoursquareClient? foursquareClient,
    OsmRestaurantClient? osmClient,
    MealApiClient? mealClient,
    ReviewApiClient? reviewClient,
    WikimediaFoodImageClient? wikimediaClient,
  })  : googlePlacesClient = googlePlacesClient ?? GooglePlacesClient(),
        foursquareClient = foursquareClient ?? FoursquareClient(),
        osmClient = osmClient ?? OsmRestaurantClient(),
        mealClient = mealClient ?? MealApiClient(),
        reviewClient = reviewClient ?? ReviewApiClient(),
        wikimediaClient = wikimediaClient ?? WikimediaFoodImageClient();

  String? _coordKey(double? lat, double? lon) {
    if (lat == null || lon == null) return null;
    return '${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';
  }

  /// Menghapus cache agar data baru diambil untuk lokasi terbaru.
  void clearCache() {
    _cachedCoordKey = null;
    _cachedRestaurants = null;
    _cachedMenus = null;
    _cachedReviews = null;
  }

  /// Memuat cache restoran terdekat dari disk agar beranda tampil instan
  /// saat aplikasi baru dibuka (jika lokasi masih dalam radius ~1 km).
  Future<List<RestaurantModel>> loadDiskCachedRestaurants({
    double? latitude,
    double? longitude,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_diskCacheKey);
      if (raw == null || raw.isEmpty) return const [];

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedLat = (decoded['lat'] as num?)?.toDouble();
      final cachedLon = (decoded['lon'] as num?)?.toDouble();

      if (latitude != null &&
          longitude != null &&
          cachedLat != null &&
          cachedLon != null) {
        final driftMeters = LocationService.calculateDistanceMeters(
          latitude,
          longitude,
          cachedLat,
          cachedLon,
        );
        if (driftMeters > 1000) return const [];
      }

      final items = (decoded['items'] as List<dynamic>?) ?? const [];
      final list = <RestaurantModel>[];
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final lat = (item['latitude'] as num?)?.toDouble();
        final lon = (item['longitude'] as num?)?.toDouble();
        final name = (item['name'] ?? '').toString();
        if (lat == null ||
            lon == null ||
            name.isEmpty ||
            _looksLikeStreetName(name)) {
          continue;
        }

        final distance = (latitude != null && longitude != null)
            ? LocationService.calculateDistanceMeters(
                latitude,
                longitude,
                lat,
                lon,
              )
            : null;

        final category = (item['category'] ?? 'Restoran').toString();
        final rawPriceTag = (item['priceTag'] ?? '').toString().trim();
        list.add(
          RestaurantModel(
            id: (item['id'] ?? '').toString(),
            name: name,
            category: category,
            categoryTags: _resolveTags(category),
            address: (item['address'] ?? '').toString(),
            latitude: lat,
            longitude: lon,
            hours: (item['hours'] ?? '').toString(),
            phone: (item['phone'] ?? '').toString(),
            description: (item['description'] ?? '').toString(),
            imageAsset: (item['imageAsset'] ?? '').toString(),
            galleryAssets: (item['imageAsset'] ?? '').toString().isNotEmpty
                ? [(item['imageAsset'] ?? '').toString()]
                : const [],
            distanceFromUser: distance,
            distanceTag:
                distance != null ? LocationService.distanceTag(distance) : '',
            priceTag: rawPriceTag.isNotEmpty
                ? rawPriceTag
                : PriceRangeHelper.inferForVenue(
                    name: name,
                    category: category,
                  ),
            reviews: [],
          ),
        );
      }
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveDiskCachedRestaurants({
    required double latitude,
    required double longitude,
    required List<RestaurantModel> items,
  }) async {
    if (items.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        'lat': latitude,
        'lon': longitude,
        'items': items
            .take(25)
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'category': r.category,
                'address': r.address,
                'latitude': r.latitude,
                'longitude': r.longitude,
                'hours': r.hours,
                'phone': r.phone,
                'description': r.description,
                'imageAsset': r.imageAsset,
                'priceTag': r.priceTag,
              },
            )
            .toList(),
      });
      await prefs.setString(_diskCacheKey, encoded);
    } catch (_) {}
  }

  /// Mengambil restoran nyata di sekitar koordinat pengguna, diurutkan
  /// berdasarkan jarak Haversine terdekat.
  Future<List<RestaurantModel>> getEnrichedRestaurants({
    String? query,
    String? category,
    double? latitude,
    double? longitude,
  }) async {
    final key = _coordKey(latitude, longitude);
    if (_cachedRestaurants != null &&
        _cachedCoordKey == key &&
        (query == null || query.isEmpty)) {
      return _cachedRestaurants!;
    }

    final data = await _fetchNearbyPlaces(
      query: query ?? 'restaurant',
      latitude: latitude,
      longitude: longitude,
    );
    if (data.isEmpty) return const [];

    // Ambil foto kuliner Indonesia asli dari Wikimedia Commons per kategori
    // untuk restoran yang belum punya foto dari Google Places / Foursquare / OSM.
    final neededBuckets = <String>{
      for (final place in data)
        if (place.imageUrl.isEmpty)
          WikimediaFoodImageClient.detectBucket(place.name, place.category),
    };
    final wikiPhotos = neededBuckets.isNotEmpty
        ? await wikimediaClient.fetchBuckets(neededBuckets)
        : const <String, List<String>>{};

    final list = <RestaurantModel>[];
    for (final place in data) {
      final distance = (latitude != null && longitude != null)
          ? LocationService.calculateDistanceMeters(
              latitude,
              longitude,
              place.latitude,
              place.longitude,
            )
          : null;

      String resolvedImage = place.imageUrl;
      if (resolvedImage.isEmpty) {
        final bucket =
            WikimediaFoodImageClient.detectBucket(place.name, place.category);
        final pool = wikiPhotos[bucket] ?? wikiPhotos['umum'] ?? const [];
        if (pool.isNotEmpty) {
          final seed = '${place.id}_${place.name}'.hashCode.abs();
          resolvedImage = pool[seed % pool.length];
        }
      }

      list.add(
        RestaurantModel(
          id: place.id,
          name: place.name,
          category: place.category,
          categoryTags: _resolveTags(place.category),
          address: place.address,
          latitude: place.latitude,
          longitude: place.longitude,
          hours: place.hours,
          phone: place.phone,
          description: place.name.isEmpty
              ? ''
              : '${place.name} menyajikan kuliner '
                  '${place.category} pilihan.',
          imageAsset: resolvedImage,
          galleryAssets: [
            if (resolvedImage.isNotEmpty) resolvedImage,
          ],
          reviewerCount: '',
          distanceFromUser: distance,
          distanceTag:
              distance != null ? LocationService.distanceTag(distance) : '',
          priceTag: PriceRangeHelper.inferForVenue(
            name: place.name,
            category: place.category,
          ),
          userHistoryComment: '',
          reviews: [],
        ),
      );
    }

    if (latitude != null && longitude != null) {
      list.sort((a, b) {
        final da = a.distanceFromUser ?? double.infinity;
        final db = b.distanceFromUser ?? double.infinity;
        return da.compareTo(db);
      });
    }

    if (query == null || query.isEmpty) {
      _cachedCoordKey = key;
      _cachedRestaurants = list;
      if (latitude != null && longitude != null) {
        _saveDiskCachedRestaurants(
          latitude: latitude,
          longitude: longitude,
          items: list,
        );
      }
    }
    return list;
  }

  /// Mengambil hasil Foursquare dan OpenStreetMap secara paralel lalu
  /// menggabungkan dan mengurutkannya dari jarak koordinat terdekat.
  Future<List<_PlaceData>> _fetchNearbyPlaces({
    required String query,
    double? latitude,
    double? longitude,
  }) async {
    final places = <_PlaceData>[];
    final seen = <String>{};

    void addIfNew(_PlaceData place) {
      final key = place.name.trim().toLowerCase();
      if (key.isEmpty || _looksLikeStreetName(key) || !seen.add(key)) return;
      places.add(place);
    }

    final googleFuture = (latitude != null && longitude != null)
        ? googlePlacesClient.searchNearby(
            latitude: latitude,
            longitude: longitude,
            maxResultCount: 20,
          )
        : Future.value(const <GooglePlaceVenue>[]);
    final fsqFuture = foursquareClient.searchVenues(
      query: query,
      latitude: latitude,
      longitude: longitude,
      limit: 12,
    );
    final osmFuture = (latitude != null && longitude != null)
        ? osmClient.searchNearby(
            latitude: latitude,
            longitude: longitude,
            limit: 30,
          )
        : Future.value(const <OsmRestaurant>[]);

    final results = await Future.wait([googleFuture, fsqFuture, osmFuture]);
    final googleVenues = results[0] as List<GooglePlaceVenue>;
    final venues = results[1] as List<FoursquareVenue>;
    final osmPlaces = results[2] as List<OsmRestaurant>;

    // Prioritas 1: Google Places API (foto asli, jam buka, telepon, koordinat akurat)
    for (final g in googleVenues) {
      addIfNew(
        _PlaceData(
          id: g.id,
          name: g.name,
          address: g.formattedAddress,
          category: g.categoryName.isEmpty ? 'Restoran' : g.categoryName,
          latitude: g.latitude,
          longitude: g.longitude,
          hours: g.hours,
          phone: g.phone,
          imageUrl: g.photoUrl,
        ),
      );
    }

    for (final v in venues) {
      addIfNew(
        _PlaceData(
          id: v.fsqId,
          name: v.name,
          address: v.formattedAddress,
          category: v.categoryName.isEmpty ? 'Restoran' : v.categoryName,
          latitude: v.latitude,
          longitude: v.longitude,
          hours: v.hours ?? '',
          phone: '',
          imageUrl: v.photoUrl ?? '',
        ),
      );
    }

    for (final p in osmPlaces) {
      addIfNew(
        _PlaceData(
          id: p.id,
          name: p.name,
          address: p.address,
          category: p.category.isEmpty ? 'Restoran' : p.category,
          latitude: p.latitude,
          longitude: p.longitude,
          hours: p.hours,
          phone: p.phone,
          imageUrl: p.imageUrl,
        ),
      );
    }

    if (latitude != null && longitude != null && places.length > 1) {
      places.sort((a, b) {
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
    }

    return places;
  }

  /// Mengambil katalog menu dari DummyJSON Recipes API.
  Future<List<MenuModel>> getEnrichedMenus({
    String? category,
    int limit = 50,
  }) async {
    if (_cachedMenus != null && (category == null || category.isEmpty)) {
      return _cachedMenus!;
    }

    try {
      final recipes = await mealClient.fetchRecipes(limit: limit);
      if (recipes.isEmpty) return const [];

      final menus = recipes.map((recipe) {
        return MenuModel(
          id: recipe.id,
          restaurantId: '',
          name: recipe.name,
          price: recipe.priceFormatted,
          description: recipe.instructions,
          imageAsset: '',
          networkImageUrl:
              recipe.imageUrl.isNotEmpty ? recipe.imageUrl : null,
          restaurantName: recipe.cuisine,
          restaurantCategory: recipe.category,
          reviewerCount: '${recipe.rating}',
          categoryTag: recipe.category,
          ingredients: recipe.ingredients,
          calories: recipe.calories,
          reviews: [],
        );
      }).toList();

      final filtered = category != null && category.isNotEmpty
          ? menus
              .where((m) =>
                  m.categoryTag.toLowerCase().contains(category.toLowerCase()) ||
                  m.restaurantCategory
                      .toLowerCase()
                      .contains(category.toLowerCase()))
              .toList()
          : menus;

      if (category == null || category.isEmpty) {
        _cachedMenus = menus;
      }
      return filtered;
    } catch (_) {
      return const [];
    }
  }

  /// Mengambil ulasan pelanggan nyata dengan avatar dari RandomUser.me
  /// dan isi komentar dari DummyJSON Comments API.
  Future<List<ReviewModel>> getRealCustomerReviews({int count = 6}) async {
    if (_cachedReviews != null && _cachedReviews!.length >= count) {
      return _cachedReviews!;
    }

    try {
      final real = await reviewClient.fetchCustomerReviews(count: count);
      final list = real.map((r) {
        return ReviewModel(
          userName: r.reviewerName,
          comment: r.comment,
          avatarAsset: r.avatarUrl,
          rating: r.rating,
        );
      }).toList();

      _cachedReviews = list;
      return list;
    } catch (_) {
      return _cachedReviews ?? const [];
    }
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

  List<String> _resolveTags(String category) {
    final lower = category.toLowerCase();
    final tags = <String>[];
    if (lower.contains('ayam') || lower.contains('chicken')) tags.add('Ayam');
    if (lower.contains('nasi') || lower.contains('rice')) tags.add('Nasi');
    if (lower.contains('seafood') || lower.contains('ikan')) tags.add('Seafood');
    if (lower.contains('mie') || lower.contains('noodle')) tags.add('Mie');
    if (lower.contains('cafe') ||
        lower.contains('coffee') ||
        lower.contains('minuman')) {
      tags.add('Minuman');
    }
    return tags;
  }
}

class _PlaceData {
  final String id;
  final String name;
  final String address;
  final String category;
  final double latitude;
  final double longitude;
  final String hours;
  final String phone;
  final String imageUrl;

  const _PlaceData({
    required this.id,
    required this.name,
    required this.address,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.hours = '',
    this.phone = '',
    this.imageUrl = '',
  });
}
