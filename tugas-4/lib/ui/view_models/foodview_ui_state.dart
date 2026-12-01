import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/advanced_dart/api_state.dart';
import '../../core/auth/authorization_policy.dart';
import '../../core/network/foursquare_client.dart';
import '../../core/network/restaurant_place_result.dart';
import '../../core/repositories/foodview_aggregator_repository.dart';
import '../../core/utils/price_range_helper.dart';
import '../../data/services/firebase_hybrid_service.dart';
import '../../data/services/local_notification_service.dart';
import '../../data/services/location_service.dart';
import '../../data/services/open_culinary_api_service.dart';

enum AppActiveRole { user, pemilikRestoran }

class MenuModel {
  final String id;
  final String restaurantId;
  String name;
  String price;
  String description;
  String imageAsset;
  final String? networkImageUrl;
  String fileName;
  final String restaurantName;
  final String restaurantCategory;
  final String restaurantAddress;
  final String reviewerCount;
  final String categoryTag;
  final List<String> ingredients;
  final int calories;
  bool isFavorite;
  final List<ReviewModel> reviews;

  MenuModel({
    required this.id,
    this.restaurantId = '',
    required this.name,
    required this.price,
    required this.description,
    required this.imageAsset,
    this.networkImageUrl,
    this.fileName = '',
    this.restaurantName = '',
    this.restaurantCategory = '',
    this.restaurantAddress = '',
    this.reviewerCount = '',
    this.categoryTag = '',
    this.ingredients = const [],
    this.calories = 0,
    this.isFavorite = false,
    List<ReviewModel>? reviews,
  }) : reviews = reviews ?? [];

  double get averageRating {
    if (reviews.isEmpty) return 0;
    return reviews.map((r) => r.rating).reduce((a, b) => a + b) /
        reviews.length;
  }
}

class RestaurantModel {
  final String id;
  final String name;
  final String category;
  final List<String> categoryTags;
  final String address;
  final double latitude;
  final double longitude;
  final String hours;
  final String phone;
  final String description;
  final String imageAsset;
  final List<String> galleryAssets;
  final String reviewerCount;
  String distanceTag;
  final String priceTag;
  final bool is24Hours;
  final String userHistoryComment;
  bool isFavorite;
  final List<ReviewModel> reviews;
  double? distanceFromUser; // Jarak dari lokasi pengguna (meter)

  RestaurantModel({
    required this.id,
    required this.name,
    required this.category,
    this.categoryTags = const [],
    required this.address,
    required this.latitude,
    required this.longitude,
    this.hours = '',
    this.phone = '',
    required this.description,
    required this.imageAsset,
    this.galleryAssets = const [],
    this.reviewerCount = '',
    this.distanceTag = '',
    this.priceTag = '',
    this.is24Hours = false,
    this.userHistoryComment = '',
    this.isFavorite = false,
    this.distanceFromUser,
    List<ReviewModel>? reviews,
  }) : reviews = reviews ?? [];

  double get averageRating {
    if (reviews.isEmpty) return 0;
    return reviews.map((r) => r.rating).reduce((a, b) => a + b) /
        reviews.length;
  }
}

/// Model review yang siap Firebase (field opsional untuk Firestore)
class ReviewModel {
  final String userName;
  final String comment;
  final String avatarAsset;
  final double rating;
  final String? firestoreId; // ID dokumen Firestore (diisi saat sync)
  final DateTime? createdAt; // Timestamp untuk Firestore

  const ReviewModel({
    required this.userName,
    required this.comment,
    required this.avatarAsset,
    this.rating = 0,
    this.firestoreId,
    this.createdAt,
  });
}

class OwnerNotificationModel {
  final String id;
  final String restaurantId;
  final String targetType;
  final String menuName;
  final String userName;
  final String comment;
  final int stars;
  final String avatarAsset;
  final bool isRead;
  final DateTime? createdAt;

  const OwnerNotificationModel({
    this.id = '',
    this.restaurantId = '',
    this.targetType = 'restaurant',
    required this.menuName,
    required this.userName,
    this.comment = '',
    this.stars = 0,
    required this.avatarAsset,
    this.isRead = false,
    this.createdAt,
  });

  OwnerNotificationModel copyWith({bool? isRead}) {
    return OwnerNotificationModel(
      id: id,
      restaurantId: restaurantId,
      targetType: targetType,
      menuName: menuName,
      userName: userName,
      comment: comment,
      stars: stars,
      avatarAsset: avatarAsset,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory OwnerNotificationModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final ts = data['createdAt'];
    DateTime? parsedDate;
    if (ts is Timestamp) {
      parsedDate = ts.toDate();
    } else if (ts is String) {
      parsedDate = DateTime.tryParse(ts);
    }
    return OwnerNotificationModel(
      id: id,
      restaurantId: (data['restaurantId'] ?? '').toString(),
      targetType: (data['targetType'] ?? 'restaurant').toString(),
      menuName: (data['menuName'] ?? 'Restoran Anda').toString(),
      userName: (data['userName'] ?? 'Pelanggan').toString(),
      comment: (data['comment'] ?? '').toString(),
      stars: (data['stars'] as num?)?.toInt() ?? 0,
      avatarAsset: (data['avatarAsset'] ?? '').toString(),
      isRead: data['isRead'] == true,
      createdAt: parsedDate,
    );
  }
}

/// ViewModel utama (Provider State Management) yang menghubungkan:
/// - Seluruh tampilan & interaksi `USER` dan `PEMILIK RESTORAN`
/// - Integrasi 3 Open-Source REST API (`OpenCulinaryApiService`) dengan `sealed class ApiState<T>`
/// - Integrasi Firebase & Push Notifications (`FirebaseHybridService`)
/// - GPS Lokasi untuk menampilkan restoran terdekat
class FoodViewUiState extends ChangeNotifier {
  final OpenCulinaryApiService _openApiService = OpenCulinaryApiService();
  final FirebaseHybridService _firebaseService = FirebaseHybridService.instance;
  final FoodViewAggregatorRepository _aggregatorRepo = FoodViewAggregatorRepository();
  final LocationService _locationService = LocationService.instance;
  final FoursquareClient _foursquareClient = FoursquareClient();

  FoodViewAggregatorRepository get aggregatorRepository => _aggregatorRepo;

  bool _isLoadingAggregator = false;
  bool get isLoadingAggregator => _isLoadingAggregator;

  String? _aggregatorError;
  String? get aggregatorError => _aggregatorError;

  // Lokasi pengguna saat ini
  double? _userLatitude;
  double? _userLongitude;
  double? get userLatitude => _userLatitude;
  double? get userLongitude => _userLongitude;

  String _currentAreaName = 'Lokasi tidak terdeteksi';
  String get currentAreaName => _currentAreaName;

  static const String _manualLocationKey = 'foodview_manual_location';
  bool _hasManualLocation = false;
  bool get hasManualLocation => _hasManualLocation;

  void _setLocation(double latitude, double longitude, String areaName) {
    _userLatitude = latitude;
    _userLongitude = longitude;
    _currentAreaName = areaName;
    _applyDistanceSorting();
  }

  Future<bool> _loadManualLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_manualLocationKey);
      if (raw == null || raw.isEmpty) return false;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      final latitude = (decoded['latitude'] as num?)?.toDouble();
      final longitude = (decoded['longitude'] as num?)?.toDouble();
      if (latitude == null || longitude == null) return false;

      final name = (decoded['name'] as String?)?.trim() ?? '';
      _hasManualLocation = true;
      _setLocation(
        latitude,
        longitude,
        name.isEmpty ? 'Lokasi pilihan' : name,
      );
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Menyimpan lokasi pilihan pengguna dan memuat ulang data di sekitarnya.
  Future<void> setManualLocation(
    double latitude,
    double longitude,
    String name,
  ) async {
    _hasManualLocation = true;
    _isLoadingAggregator = true;
    _setLocation(
      latitude,
      longitude,
      name.trim().isEmpty ? 'Lokasi pilihan' : name.trim(),
    );
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _manualLocationKey,
        jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'name': name.trim(),
        }),
      );
    } catch (_) {}

    _aggregatorRepo.clearCache();
    await fetchAggregatedMultiApiData();
  }

  /// Menghapus lokasi pilihan dan kembali ke deteksi otomatis.
  Future<void> clearManualLocation() async {
    _hasManualLocation = false;
    _isLoadingAggregator = true;
    _currentAreaName = 'Lokasi tidak terdeteksi';
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_manualLocationKey);
    } catch (_) {}
    await refreshLocation();
    _aggregatorRepo.clearCache();
    await fetchAggregatedMultiApiData();
  }

  Future<void> _resolveAreaName() async {
    if (_userLatitude == null || _userLongitude == null) return;
    final name = await _openApiService.reverseGeocodeArea(
      _userLatitude!,
      _userLongitude!,
    );
    _currentAreaName = name ?? 'Lokasi terdeteksi (GPS)';
    notifyListeners();
  }

  /// Mencoba ulang deteksi lokasi. Dipakai saat pengguna menarik layar.
  Future<void> refreshLocation() async {
    if (_hasManualLocation) return;

    final position = await _locationService.getCurrentPosition();
    if (position != null) {
      _setLocation(
        position.latitude,
        position.longitude,
        'Mendeteksi lokasi...',
      );
      _applyDistanceSorting();
      _aggregatorRepo.clearCache();
      notifyListeners();
      await _resolveAreaName();
      return;
    }

    final approximate = await _locationService.getApproximateLocation();
    if (approximate != null) {
      _setLocation(
        approximate.latitude,
        approximate.longitude,
        approximate.areaName.isNotEmpty
            ? '${approximate.areaName} (perkiraan)'
            : 'Lokasi perkiraan',
      );
      _applyDistanceSorting();
      _aggregatorRepo.clearCache();
      notifyListeners();
    }
  }

  FoodViewUiState() {
    _initializeServices();
  }

  final Set<String> _apiVenueIds = {};
  final Set<String> _ownerRestaurantIds = {};
  final Map<String, List<ReviewModel>> _persistedReviewsByTarget = {};

  /// Mengembalikan daftar restoran untuk feed utama, diurutkan mutlak dari
  /// jarak koordinat terdekat ke posisi pengguna saat ini (maks. 15 terdekat),
  /// sambil memastikan restoran yang didaftarkan oleh pemilik tetap muncul di feed.
  List<RestaurantModel> get closestFeedRestaurants {
    if (restaurants.isEmpty) return const [];
    final sorted = List<RestaurantModel>.from(restaurants);
    if (_userLatitude != null && _userLongitude != null) {
      sorted.sort((a, b) {
        final da = a.distanceFromUser ?? double.infinity;
        final db = b.distanceFromUser ?? double.infinity;
        return da.compareTo(db);
      });
    }
    final top = sorted.take(15).toList();
    final topIds = top.map((r) => r.id).toSet();
    final pinned = sorted.where(
      (r) =>
          (_ownerRestaurantIds.contains(r.id) || r.id == activeOwnerRestaurantId) &&
          !topIds.contains(r.id),
    );
    for (final ownerResto in pinned) {
      if (top.length >= 15) {
        top.removeLast();
      }
      top.add(ownerResto);
    }
    return top;
  }

  void _applyDistanceSorting() {
    if (_userLatitude != null && _userLongitude != null) {
      for (final r in restaurants) {
        r.distanceFromUser = LocationService.calculateDistanceMeters(
          _userLatitude!,
          _userLongitude!,
          r.latitude,
          r.longitude,
        );
        r.distanceTag = LocationService.distanceTag(r.distanceFromUser!);
      }
      restaurants.sort((a, b) {
        final da = a.distanceFromUser ?? double.infinity;
        final db = b.distanceFromUser ?? double.infinity;
        return da.compareTo(db);
      });
    }
  }

  Future<void> _initializeServices() async {
    await _firebaseService.initialize();

    // Pulihkan sesi autentikasi terakhir jika ada (Firebase Auth / lokal)
    final restoredProfile = await _firebaseService.restoreSession();
    if (restoredProfile != null) {
      _applyAuthProfile(restoredProfile);
      notifyListeners();
    }

    // 1. Lokasi pilihan pengguna menang atas deteksi otomatis.
    final hasManualLocation = await _loadManualLocation();

    // 2. Jika belum ada lokasi manual, ambil last-known GPS secara instan (~10ms)
    //    agar feed langsung mulai dimuat tanpa menunggu GPS fix 8 detik.
    if (!hasManualLocation) {
      final cachedPos = await _locationService.getLastKnownPosition();
      if (cachedPos != null) {
        _setLocation(
          cachedPos.latitude,
          cachedPos.longitude,
          'Mendeteksi lokasi...',
        );
      }
    }

    // 3. Tampilkan cache disk restoran terdekat seketika bila tersedia & dekat
    final diskCached = await _aggregatorRepo.loadDiskCachedRestaurants(
      latitude: _userLatitude,
      longitude: _userLongitude,
    );
    if (diskCached.isNotEmpty) {
      for (final r in diskCached) {
        _apiVenueIds.add(r.id);
        if (!restaurants.any((existing) => existing.id == r.id)) {
          restaurants.add(r);
        }
      }
      _applyDistanceSorting();
      notifyListeners();
    }

    // 4. Jalankan Firestore, review, feed restoran, open API, dan GPS secara paralel
    await Future.wait([
      _loadFirestoreRestaurants(),
      _loadFirestoreMenus(),
      _loadFirestoreReviews(),
      if (_userLatitude != null && _userLongitude != null)
        fetchAggregatedMultiApiData(),
      loadOpenApiDishes(),
      loadWeatherRecommendation(),
      if (!hasManualLocation) _refreshCoordinatesAndFeed(),
      if (hasManualLocation) _resolveAreaName(),
    ]);
  }

  Future<void> _loadFirestoreReviews() async {
    final rows = await _firebaseService.fetchReviewsFromFirestore();
    if (rows.isEmpty) return;

    _persistedReviewsByTarget.clear();
    for (final row in rows) {
      final targetId = (row['targetId'] ?? '').toString();
      if (targetId.isEmpty) continue;
      final review = ReviewModel(
        userName: (row['userName'] ?? 'Pelanggan').toString(),
        comment: (row['comment'] ?? '').toString(),
        avatarAsset: '',
        rating: (row['stars'] as num?)?.toDouble() ?? 0,
        firestoreId: (row['id'] ?? '').toString(),
        createdAt: DateTime.tryParse((row['createdAt'] ?? '').toString()),
      );
      _persistedReviewsByTarget.putIfAbsent(targetId, () => []).add(review);
    }

    _attachPersistedReviewsToTargets();
    notifyListeners();
  }

  void _attachPersistedReviewsToTargets() {
    if (_persistedReviewsByTarget.isEmpty) return;

    void mergeInto(List<ReviewModel> targetList, String targetId) {
      final persisted = _persistedReviewsByTarget[targetId];
      if (persisted == null || persisted.isEmpty) return;
      for (final review in persisted) {
        final alreadyPresent = targetList.any(
          (existing) =>
              (review.firestoreId != null &&
                  review.firestoreId!.isNotEmpty &&
                  existing.firestoreId == review.firestoreId) ||
              (existing.userName == review.userName &&
                  existing.comment == review.comment &&
                  existing.rating == review.rating),
        );
        if (!alreadyPresent) {
          targetList.add(review);
        }
      }
      targetList.sort((a, b) {
        final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
    }

    for (final r in restaurants) {
      mergeInto(r.reviews, r.id);
    }
    for (final m in menus) {
      mergeInto(m.reviews, m.id);
    }
  }

  Future<void> _refreshCoordinatesAndFeed() async {
    final prevLat = _userLatitude;
    final prevLon = _userLongitude;

    final position = await _locationService.getCurrentPosition();
    if (position != null) {
      final movedMeters = (prevLat != null && prevLon != null)
          ? LocationService.calculateDistanceMeters(
              prevLat,
              prevLon,
              position.latitude,
              position.longitude,
            )
          : double.infinity;

      _setLocation(
        position.latitude,
        position.longitude,
        'Mendeteksi lokasi...',
      );
      _applyDistanceSorting();
      notifyListeners();

      await Future.wait([
        _resolveAreaName(),
        if (prevLat == null || prevLon == null || movedMeters > 300)
          fetchAggregatedMultiApiData(),
      ]);
      return;
    }

    // Jika GPS gagal dan belum punya koordinat, pakai perkiraan IP
    if (_userLatitude == null || _userLongitude == null) {
      final approximate = await _locationService.getApproximateLocation();
      if (approximate != null) {
        _setLocation(
          approximate.latitude,
          approximate.longitude,
          approximate.areaName.isNotEmpty
              ? approximate.areaName
              : 'Lokasi perkiraan',
        );
        notifyListeners();
        await fetchAggregatedMultiApiData();
      }
    } else {
      await _resolveAreaName();
    }
  }

  /// Multi-API Orchestration: Menarik restoran terdekat berdasarkan koordinat
  /// secara paralel tanpa menunggu katalog menu selesai.
  Future<void> fetchAggregatedMultiApiData() async {
    _isLoadingAggregator = true;
    _aggregatorError = null;
    notifyListeners();

    final menusFuture = _aggregatorRepo.getEnrichedMenus();

    try {
      final enrichedVenues = await _aggregatorRepo.getEnrichedRestaurants(
        latitude: _userLatitude,
        longitude: _userLongitude,
      );
      if (enrichedVenues.isNotEmpty) {
        final existingReviewsById = <String, List<ReviewModel>>{
          for (final r in restaurants)
            if (r.reviews.isNotEmpty) r.id: r.reviews,
        };

        // Hapus venue API lama agar hasil selalu mencerminkan koordinat aktif
        final newIds = enrichedVenues.map((e) => e.id).toSet();
        restaurants.removeWhere(
          (r) => _apiVenueIds.contains(r.id) && !newIds.contains(r.id),
        );
        _apiVenueIds
          ..clear()
          ..addAll(newIds);

        for (final venue in enrichedVenues) {
          final preservedReviews = existingReviewsById[venue.id];
          if (preservedReviews != null) {
            venue.reviews.addAll(preservedReviews);
          }
          if (_userLatitude != null && _userLongitude != null) {
            venue.distanceFromUser = LocationService.calculateDistanceMeters(
              _userLatitude!,
              _userLongitude!,
              venue.latitude,
              venue.longitude,
            );
            venue.distanceTag = LocationService.distanceTag(
              venue.distanceFromUser!,
            );
          }
          final idx = restaurants.indexWhere((r) => r.id == venue.id);
          if (idx >= 0) {
            restaurants[idx] = venue;
          } else {
            restaurants.add(venue);
          }
        }
        _applyDistanceSorting();
        _attachPersistedReviewsToTargets();
      }
    } catch (e) {
      _aggregatorError = e.toString();
    } finally {
      // Langsung hentikan spinner feed restoran begitu daftar restoran siap
      _isLoadingAggregator = false;
      notifyListeners();
    }

    try {
      final enrichedMenus = await menusFuture;
      if (enrichedMenus.isNotEmpty) {
        for (final m in enrichedMenus) {
          final idx = menus.indexWhere((existing) => existing.id == m.id);
          if (idx >= 0) {
            menus[idx] = m;
          } else {
            menus.add(m);
          }
        }
        _attachPersistedReviewsToTargets();
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Mencari restoran dari Foursquare dan OpenStreetMap untuk mengisi formulir.
  Future<List<RestaurantPlaceResult>> searchRestaurantPlaces(
    String query,
  ) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return const [];

    final results = <RestaurantPlaceResult>[];

    final venues = await _foursquareClient.searchVenues(
      query: cleanQuery,
      latitude: _userLatitude,
      longitude: _userLongitude,
      limit: 5,
    );
    for (final venue in venues) {
      results.add(
        RestaurantPlaceResult(
          name: venue.name,
          address: venue.formattedAddress,
          category: venue.categoryName,
          hours: venue.hours ?? '',
          imageUrl: venue.photoUrl ?? '',
          latitude: venue.latitude,
          longitude: venue.longitude,
          source: 'Foursquare',
        ),
      );
    }

    final osmResults = await _openApiService.searchAddressOnOsm(cleanQuery);
    for (final place in osmResults) {
      final name = place.displayName.split(',').first.trim();
      results.add(
        RestaurantPlaceResult(
          name: name,
          address: place.displayName,
          latitude: place.latitude,
          longitude: place.longitude,
          source: 'OpenStreetMap',
        ),
      );
    }

    return results;
  }

  /// Menyimpan entri restoran milik pemilik yang sedang aktif.
  /// Data selalu masuk ke state; Firestore diisi bila terhubung.
  Future<({bool saved, bool synced})> saveOwnerRestaurant({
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
    if (!hasPermission(AppPermission.manageMenus)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.manageMenus);
      notifyListeners();
      return (saved: false, synced: false);
    }

    final restaurantId = activeOwnerRestaurantId.isNotEmpty
        ? activeOwnerRestaurantId
        : 'r_owner_${DateTime.now().millisecondsSinceEpoch}';

    final effectivePriceTag = priceTag.trim().isNotEmpty
        ? priceTag.trim()
        : PriceRangeHelper.inferForVenue(name: name, category: category);

    final restaurant = RestaurantModel(
      id: restaurantId,
      name: name,
      category: category,
      address: address,
      latitude: latitude,
      longitude: longitude,
      hours: hours,
      phone: phone,
      description: description,
      imageAsset: imageUrl,
      galleryAssets: imageUrl.isEmpty ? const [] : [imageUrl],
      priceTag: effectivePriceTag,
    );

    final index = restaurants.indexWhere((r) => r.id == restaurantId);
    if (index >= 0) {
      restaurants[index] = restaurant;
    } else {
      restaurants.add(restaurant);
    }
    _ownerRestaurantIds.add(restaurantId);

    ownerRestaurantName = name;
    ownerRestaurantAddress = address;
    ownerRestaurantBio = description;
    if (phone.isNotEmpty) ownerPhone = phone;
    _applyDistanceSorting();
    _attachPersistedReviewsToTargets();
    notifyListeners();

    final profile = _activeProfile;
    if (profile != null) {
      final updated = profile.copyWith(
        restaurantId: restaurantId,
        restaurantName: name,
        restaurantAddress: address,
        phone: phone.isNotEmpty ? phone : profile.phone,
      );
      _activeProfile = updated;
      await _firebaseService.persistProfile(updated);
    }

    final synced = await _firebaseService.saveRestaurantToFirestore(
      restaurantId: restaurantId,
      ownerUid: profile?.uid ?? '',
      name: name,
      category: category,
      address: address,
      latitude: latitude,
      longitude: longitude,
      hours: hours,
      phone: phone,
      description: description,
      imageUrl: imageUrl,
      priceTag: effectivePriceTag,
    );

    return (saved: true, synced: synced);
  }

  /// Menggabungkan entri restoran dari Firestore ke daftar restoran lokal.
  Future<void> _loadFirestoreRestaurants() async {
    final docs = await _firebaseService.fetchRestaurantsFromFirestore();
    if (docs.isEmpty) return;

    for (final doc in docs) {
      final id = (doc['id'] ?? '').toString();
      final name = (doc['name'] ?? '').toString();
      final latitude = (doc['latitude'] as num?)?.toDouble() ??
          double.tryParse((doc['latitude'] ?? '').toString()) ??
          _userLatitude ??
          -7.2575;
      final longitude = (doc['longitude'] as num?)?.toDouble() ??
          double.tryParse((doc['longitude'] ?? '').toString()) ??
          _userLongitude ??
          112.7521;
      if (id.isEmpty || name.isEmpty) {
        continue;
      }

      final imageUrl = (doc['imageUrl'] ?? '').toString();
      final category = (doc['category'] ?? '').toString();
      final rawPriceTag = (doc['priceTag'] ?? '').toString().trim();
      final restaurant = RestaurantModel(
        id: id,
        name: name,
        category: category,
        address: (doc['address'] ?? '').toString(),
        latitude: latitude,
        longitude: longitude,
        hours: (doc['hours'] ?? '').toString(),
        phone: (doc['phone'] ?? '').toString(),
        description: (doc['description'] ?? '').toString(),
        imageAsset: imageUrl,
        galleryAssets: imageUrl.isEmpty ? const [] : [imageUrl],
        priceTag: rawPriceTag.isNotEmpty
            ? rawPriceTag
            : PriceRangeHelper.inferForVenue(
                name: name,
                category: category,
              ),
      );

      final index = restaurants.indexWhere((r) => r.id == id);
      if (index >= 0) {
        restaurants[index] = restaurant;
      } else {
        restaurants.add(restaurant);
      }
      _ownerRestaurantIds.add(id);

      final ownerUid = (doc['ownerUid'] ?? '').toString();
      final matchesActiveOwner = id == activeOwnerRestaurantId ||
          (_activeProfile?.isOwner == true &&
              ownerUid.isNotEmpty &&
              ownerUid == _activeProfile!.uid);
      if (matchesActiveOwner) {
        ownerRestaurantName = restaurant.name;
        ownerRestaurantAddress = restaurant.address;
        ownerRestaurantBio = restaurant.description;
        if (restaurant.phone.isNotEmpty) ownerPhone = restaurant.phone;
      }
    }

    _applyDistanceSorting();
    _attachPersistedReviewsToTargets();
    notifyListeners();
  }

  /// Menggabungkan entri menu dari Firestore ke daftar menu lokal.
  Future<void> _loadFirestoreMenus() async {
    final docs = await _firebaseService.fetchMenusFromFirestore();
    if (docs.isEmpty) return;

    for (final doc in docs) {
      final id = (doc['id'] ?? '').toString();
      final name = (doc['name'] ?? '').toString();
      if (id.isEmpty || name.isEmpty) continue;

      final imageUrl = (doc['imageUrl'] ?? '').toString();
      final menu = MenuModel(
        id: id,
        restaurantId: (doc['restaurantId'] ?? '').toString(),
        restaurantName: (doc['restaurantName'] ?? '').toString(),
        restaurantAddress: (doc['restaurantAddress'] ?? '').toString(),
        name: name,
        price: (doc['price'] ?? '').toString(),
        description: (doc['description'] ?? '').toString(),
        imageAsset: imageUrl,
        networkImageUrl: imageUrl.isNotEmpty ? imageUrl : null,
        fileName: (doc['fileName'] ?? '').toString(),
      );

      final index = menus.indexWhere((m) => m.id == id);
      if (index >= 0) {
        menus[index] = menu;
      } else {
        menus.insert(0, menu);
      }
    }

    _attachPersistedReviewsToTargets();
    notifyListeners();
  }

  Future<void> _syncFirestoreAfterAuth() async {
    await Future.wait([
      _loadFirestoreRestaurants(),
      _loadFirestoreMenus(),
      _loadFirestoreReviews(),
    ]);
  }

  AppActiveRole _activeRole = AppActiveRole.user;
  AppActiveRole get activeRole => _activeRole;

  bool get isFirebaseConnected => _firebaseService.isFirebaseConnected;

  AuthAccountProfile? _activeProfile;
  AuthAccountProfile? get activeProfile => _activeProfile;

  bool _isUserLoggedIn = false;
  bool get isUserLoggedIn => _isUserLoggedIn;

  bool _isOwnerLoggedIn = false;
  bool get isOwnerLoggedIn => _isOwnerLoggedIn;

  UserRole get currentUserRole => _isOwnerLoggedIn
      ? UserRole.owner
      : (_isUserLoggedIn ? UserRole.user : UserRole.guest);

  String get activeOwnerRestaurantId =>
      (_activeProfile != null && _activeProfile!.restaurantId.isNotEmpty)
          ? _activeProfile!.restaurantId
          : '';

  String? lastAuthorizationError;

  bool hasPermission(AppPermission permission) {
    return AuthorizationPolicy.hasPermission(currentUserRole, permission);
  }

  bool canManageMenu(String restaurantId) {
    return AuthorizationPolicy.canManageRestaurantMenu(
      role: currentUserRole,
      ownerRestaurantId: _activeProfile?.restaurantId,
      targetRestaurantId: restaurantId,
    );
  }

  String userDisplayName = '';
  String userHandle = '';
  String userEmail = '';
  String ownerFullName = '';
  String ownerEmail = '';
  String ownerPhone = '';
  String ownerLegalFileName = '';
  String ownerRestaurantName = '';
  String ownerRestaurantAddress = '';
  String ownerRestaurantBio = '';

  int get userReviewCount {
    if (userDisplayName.isEmpty) return 0;
    var count = 0;
    for (final r in restaurants) {
      count += r.reviews.where((rev) => rev.userName == userDisplayName).length;
    }
    for (final m in menus) {
      count += m.reviews.where((rev) => rev.userName == userDisplayName).length;
    }
    return count;
  }

  void _applyAuthProfile(AuthAccountProfile profile) {
    _activeProfile = profile;
    lastAuthorizationError = null;
    if (profile.isOwner) {
      _isOwnerLoggedIn = true;
      _isUserLoggedIn = false;
      userEmail = '';
      _activeRole = AppActiveRole.pemilikRestoran;
      ownerEmail = profile.email;
      if (profile.name.isNotEmpty) ownerFullName = profile.name;
      if (profile.phone.isNotEmpty) ownerPhone = profile.phone;
      if (profile.restaurantName.isNotEmpty) {
        ownerRestaurantName = profile.restaurantName;
      }
      if (profile.restaurantAddress.isNotEmpty) {
        ownerRestaurantAddress = profile.restaurantAddress;
      }
      if (profile.legalFileName.isNotEmpty) {
        ownerLegalFileName = profile.legalFileName;
      }
      _startOwnerNotificationSync(profile);
    } else {
      _stopOwnerNotificationSync();
      _isUserLoggedIn = true;
      _isOwnerLoggedIn = false;
      ownerEmail = '';
      _activeRole = AppActiveRole.user;
      userEmail = profile.email;
      if (profile.name.isNotEmpty) userDisplayName = profile.name;
      if (profile.username.isNotEmpty) {
        userHandle = profile.username.startsWith('@')
            ? profile.username
            : '@${profile.username}';
      }
    }
  }

  // State Open-Source API menggunakan Sealed Class `ApiState<T>` (Advance Dart)
  ApiState<List<OpenApiDishModel>> _openDishesState = const ApiInitial();
  ApiState<List<OpenApiDishModel>> get openDishesState => _openDishesState;

  CulinaryWeatherContext? _weatherContext;
  CulinaryWeatherContext? get weatherContext => _weatherContext;

  Future<void> loadOpenApiDishes({String query = ''}) async {
    _openDishesState = const ApiLoading('Memuat inspirasi kuliner Open API...');
    notifyListeners();
    try {
      final list = await _openApiService.fetchOpenApiDishes(query: query);
      _openDishesState = ApiSuccess(list);
    } catch (e) {
      _openDishesState = ApiError('Gagal memuat data Open API: $e');
    }
    notifyListeners();
  }

  Future<void> loadWeatherRecommendation() async {
    _weatherContext = await _openApiService.fetchMakassarCulinaryWeather();
    notifyListeners();
  }

  Future<List<OsmPlaceResult>> searchAddressOnOsm(String query) {
    return _openApiService.searchAddressOnOsm(query);
  }

  bool setRole(AppActiveRole role) {
    if (role == AppActiveRole.pemilikRestoran &&
        !hasPermission(AppPermission.accessOwnerDashboard)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.accessOwnerDashboard);
      notifyListeners();
      return false;
    }
    _activeRole = role;
    lastAuthorizationError = null;
    notifyListeners();
    return true;
  }

  Future<String?> getRememberedEmail({required String role}) {
    return _firebaseService.getRememberedEmail(role: role);
  }

  Future<AuthResult> loginUser({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final result = await _firebaseService.signInWithEmail(
      email: email,
      password: password,
      expectedRole: 'user',
    );
    if (result.isSuccess && result.profile != null) {
      await _firebaseService.saveRememberedEmail(
        role: 'user',
        email: email,
        remember: rememberMe,
      );
      _applyAuthProfile(result.profile!);
      unawaited(_syncFirestoreAfterAuth());
      _firebaseService.triggerPushNotification(
        title: 'Selamat Datang, $userDisplayName!',
        body: result.isFirebaseAuth
            ? 'Berhasil masuk ke Firebase sebagai Pengguna FoodView.'
            : 'Berhasil masuk sebagai Pengguna FoodView.',
      );
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> registerUser({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final result = await _firebaseService.registerUserWithEmail(
      name: name,
      username: username,
      email: email,
      password: password,
    );
    if (result.isSuccess && result.profile != null) {
      _applyAuthProfile(result.profile!);
      _firebaseService.triggerPushNotification(
        title: 'Akun Berhasil Dibuat!',
        body: 'Selamat datang di FoodView, $userDisplayName.',
      );
      notifyListeners();
    }
    return result;
  }

  Future<void> logoutUser() async {
    _stopOwnerNotificationSync();
    await _firebaseService.signOut();
    _activeProfile = null;
    _isUserLoggedIn = false;
    _isOwnerLoggedIn = false;
    userEmail = '';
    userDisplayName = '';
    userHandle = '';
    ownerEmail = '';
    _activeRole = AppActiveRole.user;
    lastAuthorizationError = null;
    notifyListeners();
  }

  Future<AuthResult> loginOwner({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final result = await _firebaseService.signInWithEmail(
      email: email,
      password: password,
      expectedRole: 'owner',
    );
    if (result.isSuccess && result.profile != null) {
      await _firebaseService.saveRememberedEmail(
        role: 'owner',
        email: email,
        remember: rememberMe,
      );
      _applyAuthProfile(result.profile!);
      unawaited(_syncFirestoreAfterAuth());
      _firebaseService.triggerPushNotification(
        title: 'Dashboard $ownerRestaurantName Aktif',
        body: result.isFirebaseAuth
            ? 'Terhubung ke Firebase di panel manajemen Pemilik Restoran.'
            : 'Selamat datang di panel manajemen Pemilik Restoran.',
      );
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> registerOwner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String restaurantName,
    required String restaurantAddress,
    required String legalFileName,
  }) async {
    final result = await _firebaseService.registerOwnerWithEmail(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      restaurantName: restaurantName,
      restaurantAddress: restaurantAddress,
      legalFileName: legalFileName,
    );
    if (result.isSuccess && result.profile != null) {
      _applyAuthProfile(result.profile!);
      _firebaseService.triggerPushNotification(
        title: 'Akun $ownerRestaurantName Terdaftar!',
        body: 'Panel manajemen Pemilik Restoran siap digunakan.',
      );
      notifyListeners();
    }
    return result;
  }

  Future<void> logoutOwner() async {
    final uid = _activeProfile?.uid ?? '';
    _stopOwnerNotificationSync();
    if (uid.isNotEmpty) {
      await _firebaseService.clearOwnerFcmToken(uid);
    }
    await _firebaseService.signOut();
    _activeProfile = null;
    _isOwnerLoggedIn = false;
    _isUserLoggedIn = false;
    ownerEmail = '';
    ownerFullName = '';
    ownerPhone = '';
    ownerLegalFileName = '';
    ownerRestaurantName = '';
    ownerRestaurantAddress = '';
    ownerRestaurantBio = '';
    userEmail = '';
    _activeRole = AppActiveRole.user;
    lastAuthorizationError = null;
    notifyListeners();
  }

  // Data restoran dan menu dimuat secara dinamis dari API (tidak ada dummy lagi)
  List<MenuModel> menus = [];
  List<RestaurantModel> restaurants = [];

  /// Mengambil daftar menu milik restoran tertentu berdasarkan `restaurantId`.
  List<MenuModel> getMenusForRestaurant(RestaurantModel restaurant) {
    return menus.where((m) => m.restaurantId == restaurant.id).toList();
  }

  // Notifikasi Pemilik Restoran diisi dari ulasan yang masuk (real-time Firestore + fallback lokal).
  final List<OwnerNotificationModel> ownerNotifications = [];

  int _ownerTabIndex = 1; // Default membuka Profil Restoran
  int get ownerTabIndex => _ownerTabIndex;

  void setOwnerTabIndex(int index) {
    if (_ownerTabIndex == index) return;
    _ownerTabIndex = index;
    notifyListeners();
  }

  int get unreadOwnerNotificationCount =>
      ownerNotifications.where((n) => !n.isRead).length;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ownerNotifSub;
  bool _hasLoadedInitialOwnerNotifs = false;
  final Set<String> _seenOwnerNotifIds = {};

  void _startOwnerNotificationSync(AuthAccountProfile profile) {
    _stopOwnerNotificationSync();
    if (!_firebaseService.isFirebaseConnected || profile.uid.isEmpty) return;

    _firebaseService.syncOwnerFcmToken(
      ownerUid: profile.uid,
      restaurantId: profile.restaurantId,
    );

    _hasLoadedInitialOwnerNotifs = false;
    _seenOwnerNotifIds.clear();

    _ownerNotifSub = _firebaseService
        .watchOwnerNotifications(profile.uid)
        .listen((snapshot) {
      if (!_isOwnerLoggedIn || _activeRole != AppActiveRole.pemilikRestoran) {
        return;
      }
      final parsed = snapshot.docs
          .map((doc) => OwnerNotificationModel.fromFirestore(doc.id, doc.data()))
          .toList();

      if (_hasLoadedInitialOwnerNotifs) {
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added &&
              !_seenOwnerNotifIds.contains(change.doc.id)) {
            final item = OwnerNotificationModel.fromFirestore(
              change.doc.id,
              change.doc.data() ?? {},
            );
            if (!item.isRead) {
              final title = 'Komentar Baru untuk ${item.menuName}';
              final body = item.comment.isNotEmpty
                  ? '${item.userName} (${item.stars}★): "${item.comment}"'
                  : '${item.userName} memberi ${item.stars} bintang.';

              _firebaseService.triggerPushNotification(
                title: title,
                body: body,
                targetScreen: 'owner_notifications',
                restaurantId: item.restaurantId,
                comment: item.comment,
              );

              LocalNotificationService.instance.showOwnerReviewNotification(
                id: change.doc.id.hashCode,
                title: title,
                body: body,
                payload: 'owner_notifications',
              );
            }
          }
        }
      }

      for (final doc in snapshot.docs) {
        _seenOwnerNotifIds.add(doc.id);
      }
      _hasLoadedInitialOwnerNotifs = true;

      ownerNotifications
        ..clear()
        ..addAll(parsed);
      notifyListeners();
    }, onError: (Object error) {
      debugPrint('Owner notification stream error: $error');
    });
  }

  void _stopOwnerNotificationSync() {
    _ownerNotifSub?.cancel();
    _ownerNotifSub = null;
    _hasLoadedInitialOwnerNotifs = false;
    _seenOwnerNotifIds.clear();
  }

  Future<void> markOwnerNotificationRead(String notificationId) async {
    final idx = ownerNotifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !ownerNotifications[idx].isRead) {
      ownerNotifications[idx] = ownerNotifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
    final uid = _activeProfile?.uid ?? '';
    if (uid.isNotEmpty && notificationId.isNotEmpty) {
      await _firebaseService.markOwnerNotificationRead(
        ownerUid: uid,
        notificationId: notificationId,
      );
    }
  }

  @override
  void dispose() {
    _stopOwnerNotificationSync();
    super.dispose();
  }

  bool toggleRestaurantFavorite(String restaurantId) {
    if (!hasPermission(AppPermission.toggleFavorite)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.toggleFavorite);
      notifyListeners();
      return false;
    }
    final idx = restaurants.indexWhere((r) => r.id == restaurantId);
    if (idx != -1) {
      restaurants[idx].isFavorite = !restaurants[idx].isFavorite;
      lastAuthorizationError = null;
      notifyListeners();
      return true;
    }
    return false;
  }

  bool toggleMenuFavorite(String menuId) {
    if (!hasPermission(AppPermission.toggleFavorite)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.toggleFavorite);
      notifyListeners();
      return false;
    }
    final idx = menus.indexWhere((m) => m.id == menuId);
    if (idx != -1) {
      menus[idx].isFavorite = !menus[idx].isFavorite;
      lastAuthorizationError = null;
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Menambahkan review ke restoran (siap Firebase — data disimpan lokal + sync ke Firestore)
  bool addRestaurantReview(String restaurantId, int stars, String comment) {
    if (!hasPermission(AppPermission.writeReview)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.writeReview);
      notifyListeners();
      return false;
    }
    final idx = restaurants.indexWhere((r) => r.id == restaurantId);
    if (idx != -1) {
      final review = ReviewModel(
        userName: userDisplayName,
        comment: comment,
        avatarAsset: '',
        rating: stars.toDouble(),
        createdAt: DateTime.now(),
      );
      restaurants[idx].reviews.insert(0, review);
      _persistedReviewsByTarget.putIfAbsent(restaurantId, () => []).insert(
            0,
            review,
          );
      if (!_firebaseService.isFirebaseConnected) {
        ownerNotifications.insert(
          0,
          OwnerNotificationModel(
            id: 'local_${DateTime.now().millisecondsSinceEpoch}',
            restaurantId: restaurantId,
            targetType: 'restaurant',
            menuName: restaurants[idx].name,
            userName: userDisplayName,
            comment: comment,
            stars: stars,
            avatarAsset: '',
            createdAt: DateTime.now(),
          ),
        );
      }
      _firebaseService.syncReviewToFirestore(
        targetId: restaurantId,
        restaurantId: restaurantId,
        targetType: 'restaurant',
        targetName: restaurants[idx].name,
        userName: userDisplayName,
        comment: comment,
        stars: stars,
      );
      lastAuthorizationError = null;
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Menambahkan review ke menu (siap Firebase)
  bool addMenuReview(String menuId, int stars, String comment) {
    if (!hasPermission(AppPermission.writeReview)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.writeReview);
      notifyListeners();
      return false;
    }
    final idx = menus.indexWhere((m) => m.id == menuId);
    if (idx != -1) {
      final review = ReviewModel(
        userName: userDisplayName,
        comment: comment,
        avatarAsset: '',
        rating: stars.toDouble(),
        createdAt: DateTime.now(),
      );
      menus[idx].reviews.insert(0, review);
      _persistedReviewsByTarget.putIfAbsent(menuId, () => []).insert(
            0,
            review,
          );
      if (!_firebaseService.isFirebaseConnected) {
        ownerNotifications.insert(
          0,
          OwnerNotificationModel(
            id: 'local_${DateTime.now().millisecondsSinceEpoch}',
            restaurantId: menus[idx].restaurantId,
            targetType: 'menu',
            menuName: menus[idx].name,
            userName: userDisplayName,
            comment: comment,
            stars: stars,
            avatarAsset: '',
            createdAt: DateTime.now(),
          ),
        );
      }
      _firebaseService.syncReviewToFirestore(
        targetId: menuId,
        restaurantId: menus[idx].restaurantId,
        targetType: 'menu',
        targetName: menus[idx].name,
        userName: userDisplayName,
        comment: comment,
        stars: stars,
      );
      lastAuthorizationError = null;
      notifyListeners();
      return true;
    }
    return false;
  }

  bool addOwnerMenu({
    required String name,
    required String price,
    required String description,
    String imageAsset = '',
    String? networkImageUrl,
    String fileName = '',
    List<String> ingredients = const [],
    int calories = 0,
  }) {
    final ownerRestoId = activeOwnerRestaurantId;
    if (!hasPermission(AppPermission.manageMenus) ||
        !canManageMenu(ownerRestoId)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.manageMenus);
      notifyListeners();
      return false;
    }
    final formattedPrice =
        price.startsWith('Rp') ? price : 'Rp${price.trim()}';
    final menuId = 'm_${DateTime.now().millisecondsSinceEpoch}';
    menus.insert(
      0,
      MenuModel(
        id: menuId,
        restaurantId: ownerRestoId,
        restaurantName: ownerRestaurantName,
        restaurantAddress: ownerRestaurantAddress,
        name: name,
        price: formattedPrice,
        description: description,
        imageAsset: imageAsset,
        networkImageUrl: networkImageUrl,
        fileName: fileName,
        ingredients: ingredients,
        calories: calories,
      ),
    );
    _firebaseService.syncMenuToFirestore(
      menuId: menuId,
      restaurantId: ownerRestoId,
      restaurantName: ownerRestaurantName,
      restaurantAddress: ownerRestaurantAddress,
      name: name,
      price: formattedPrice,
      description: description,
      networkImageUrl: networkImageUrl,
      fileName: fileName,
    );
    _firebaseService.triggerPushNotification(
      title: 'Menu Baru Ditambahkan!',
      body: '$name ($formattedPrice) kini tersedia di $ownerRestaurantName.',
    );
    lastAuthorizationError = null;
    notifyListeners();
    return true;
  }

  bool updateOwnerMenu({
    required String id,
    required String name,
    required String price,
    required String description,
    String? fileName,
  }) {
    final idx = menus.indexWhere((m) => m.id == id);
    if (idx == -1) return false;
    if (!canManageMenu(menus[idx].restaurantId)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.manageMenus);
      notifyListeners();
      return false;
    }
    menus[idx].name = name;
    menus[idx].price = price.startsWith('Rp') ? price : 'Rp${price.trim()}';
    menus[idx].description = description;
    if (fileName != null) {
      menus[idx].fileName = fileName;
    }
    _firebaseService.syncMenuToFirestore(
      menuId: menus[idx].id,
      restaurantId: menus[idx].restaurantId,
      restaurantName: menus[idx].restaurantName,
      restaurantAddress: menus[idx].restaurantAddress,
      name: menus[idx].name,
      price: menus[idx].price,
      description: menus[idx].description,
      networkImageUrl: menus[idx].networkImageUrl,
      fileName: menus[idx].fileName,
    );
    lastAuthorizationError = null;
    notifyListeners();
    return true;
  }

  bool deleteOwnerMenu(String id) {
    final idx = menus.indexWhere((m) => m.id == id);
    if (idx == -1) return false;
    if (!canManageMenu(menus[idx].restaurantId)) {
      lastAuthorizationError =
          AuthorizationPolicy.deniedMessage(AppPermission.manageMenus);
      notifyListeners();
      return false;
    }
    menus.removeAt(idx);
    _firebaseService.deleteMenuFromFirestore(id);
    lastAuthorizationError = null;
    notifyListeners();
    return true;
  }
}
