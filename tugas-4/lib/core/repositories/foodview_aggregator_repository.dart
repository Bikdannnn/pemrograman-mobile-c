import '../network/foursquare_client.dart';
import '../network/meal_api_client.dart';
import '../network/osm_restaurant_client.dart';
import '../network/review_api_client.dart';
import '../../ui/view_models/foodview_ui_state.dart';

/// Aggregator Repository yang mengorkestrasikan beberapa provider API:
/// 1. Foursquare Places API (venue nyata, butuh API key)
/// 2. OpenStreetMap Overpass API (restoran di sekitar koordinat, tanpa API key)
/// 3. TheMealDB & DummyJSON Recipes (katalog hidangan, kalori, bahan)
/// 4. RandomUser.me API & DummyJSON Comments (foto reviewer & komentar)
class FoodViewAggregatorRepository {
  final FoursquareClient foursquareClient;
  final OsmRestaurantClient osmClient;
  final MealApiClient mealClient;
  final ReviewApiClient reviewClient;

  // In-memory cache untuk performa tinggi & hemat kuota
  List<RestaurantModel>? _cachedRestaurants;
  List<MenuModel>? _cachedMenus;
  List<ReviewModel>? _cachedReviews;

  FoodViewAggregatorRepository({
    FoursquareClient? foursquareClient,
    OsmRestaurantClient? osmClient,
    MealApiClient? mealClient,
    ReviewApiClient? reviewClient,
  })  : foursquareClient = foursquareClient ?? FoursquareClient(),
        osmClient = osmClient ?? OsmRestaurantClient(),
        mealClient = mealClient ?? MealApiClient(),
        reviewClient = reviewClient ?? ReviewApiClient();

  /// Menghapus cache agar data baru diambil untuk lokasi terbaru.
  void clearCache() {
    _cachedRestaurants = null;
    _cachedMenus = null;
    _cachedReviews = null;
  }

  /// Mengambil restoran nyata di sekitar pengguna.
  /// Sumber utama Foursquare (butuh API key). Bila kosong, dipakai
  /// OpenStreetMap Overpass API yang tidak butuh API key.
  Future<List<RestaurantModel>> getEnrichedRestaurants({
    String? query,
    String? category,
    double? latitude,
    double? longitude,
  }) async {
    if (_cachedRestaurants != null && (query == null || query.isEmpty)) {
      return _cachedRestaurants!;
    }

    final data = await _fetchNearbyPlaces(
      query: query ?? 'restaurant',
      latitude: latitude,
      longitude: longitude,
    );
    if (data.isEmpty) return const [];

    final realReviews = await getRealCustomerReviews(count: 6);

    final list = <RestaurantModel>[];
    for (var i = 0; i < data.length; i++) {
      final place = data[i];
      final venueReviews = <ReviewModel>[
        if (realReviews.isNotEmpty) realReviews[i % realReviews.length],
        if (realReviews.length > 1)
          realReviews[(i + 1) % realReviews.length],
      ];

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
          imageAsset: place.imageUrl,
          galleryAssets: [
            if (place.imageUrl.isNotEmpty) place.imageUrl,
          ],
          reviewerCount: '',
          distanceTag: '',
          priceTag: '',
          userHistoryComment:
              venueReviews.isNotEmpty ? venueReviews.first.comment : '',
          reviews: venueReviews,
        ),
      );
    }

    if (query == null || query.isEmpty) {
      _cachedRestaurants = list;
    }
    return list;
  }

  /// Menggabungkan hasil Foursquare dan OpenStreetMap tanpa duplikat nama.
  Future<List<_PlaceData>> _fetchNearbyPlaces({
    required String query,
    double? latitude,
    double? longitude,
  }) async {
    final places = <_PlaceData>[];
    final seen = <String>{};

    void addIfNew(_PlaceData place) {
      final key = place.name.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) return;
      places.add(place);
    }

    final venues = await foursquareClient.searchVenues(
      query: query,
      latitude: latitude,
      longitude: longitude,
      limit: 12,
    );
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

    if (latitude != null && longitude != null) {
      final osmPlaces = await osmClient.searchNearby(
        latitude: latitude,
        longitude: longitude,
        limit: 30,
      );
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
            imageUrl: '',
          ),
        );
      }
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

      final realReviews = await getRealCustomerReviews(count: 6);

      final menus = recipes.map((recipe) {
        final attachedReviews = <ReviewModel>[
          if (realReviews.isNotEmpty)
            realReviews[recipe.id.hashCode.abs() % realReviews.length],
        ];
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
          reviews: attachedReviews,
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
    required this.hours,
    required this.phone,
    required this.imageUrl,
  });
}
