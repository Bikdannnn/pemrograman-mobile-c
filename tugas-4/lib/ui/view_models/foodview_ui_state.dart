import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/advanced_dart/api_state.dart';
import '../../core/auth/authorization_policy.dart';
import '../../core/network/foursquare_client.dart';
import '../../core/network/restaurant_place_result.dart';
import '../../core/repositories/foodview_aggregator_repository.dart';
import '../../data/services/firebase_hybrid_service.dart';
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
  final String menuName;
  final String userName;
  final int stars;
  final String avatarAsset;

  const OwnerNotificationModel({
    required this.menuName,
    required this.userName,
    this.stars = 0,
    required this.avatarAsset,
  });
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
    _currentAreaName = 'Lokasi tidak terdeteksi';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_manualLocationKey);
    } catch (_) {}
    notifyListeners();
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
      _aggregatorRepo.clearCache();
      notifyListeners();
    }
  }

  FoodViewUiState() {
    _initializeServices();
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

    // Lokasi pilihan pengguna menang atas deteksi otomatis.
    final hasManualLocation = await _loadManualLocation();

    // Dapatkan lokasi pengguna: GPS dulu, lalu perkiraan dari alamat IP.
    var needsAreaName = false;
    if (!hasManualLocation) {
      final position = await _locationService.getCurrentPosition();
      if (position != null) {
        _setLocation(
          position.latitude,
          position.longitude,
          'Mendeteksi lokasi...',
        );
        needsAreaName = true;
        notifyListeners();
      } else {
        final approximate = await _locationService.getApproximateLocation();
        if (approximate != null) {
          _setLocation(
            approximate.latitude,
            approximate.longitude,
            approximate.areaName.isNotEmpty
                ? approximate.areaName
                : 'Lokasi perkiraan',
          );
          _aggregatorRepo.clearCache();
          notifyListeners();
        }
      }
    }

    await Future.wait([
      loadOpenApiDishes(),
      loadWeatherRecommendation(),
      fetchAggregatedMultiApiData(),
      _loadFirestoreRestaurants(),
      if (needsAreaName) _resolveAreaName(),
    ]);
  }

  /// Multi-API Orchestration: Menarik data riil gabungan dari Foursquare, TheMealDB, dan RandomUser
  Future<void> fetchAggregatedMultiApiData() async {
    _isLoadingAggregator = true;
    _aggregatorError = null;
    notifyListeners();
    try {
      final enrichedVenues = await _aggregatorRepo.getEnrichedRestaurants(
        latitude: _userLatitude,
        longitude: _userLongitude,
      );
      if (enrichedVenues.isNotEmpty) {
        // Hitung jarak dan sort berdasarkan kedekatan
        for (final venue in enrichedVenues) {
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
        // Sort restoran berdasarkan jarak terdekat
        restaurants.sort((a, b) {
          final da = a.distanceFromUser ?? double.infinity;
          final db = b.distanceFromUser ?? double.infinity;
          return da.compareTo(db);
        });
      }
      final enrichedMenus = await _aggregatorRepo.getEnrichedMenus();
      if (enrichedMenus.isNotEmpty) {
        for (final m in enrichedMenus) {
          final idx = menus.indexWhere((existing) => existing.id == m.id);
          if (idx >= 0) {
            menus[idx] = m;
          } else {
            menus.add(m);
          }
        }
      }
    } catch (e) {
      _aggregatorError = e.toString();
    } finally {
      _isLoadingAggregator = false;
      notifyListeners();
    }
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
    );

    final index = restaurants.indexWhere((r) => r.id == restaurantId);
    if (index >= 0) {
      restaurants[index] = restaurant;
    } else {
      restaurants.add(restaurant);
    }

    ownerRestaurantName = name;
    ownerRestaurantAddress = address;
    ownerRestaurantBio = description;
    if (phone.isNotEmpty) ownerPhone = phone;
    _applyDistanceSorting();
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
      final latitude = (doc['latitude'] as num?)?.toDouble();
      final longitude = (doc['longitude'] as num?)?.toDouble();
      if (id.isEmpty || name.isEmpty || latitude == null || longitude == null) {
        continue;
      }

      final imageUrl = (doc['imageUrl'] ?? '').toString();
      final restaurant = RestaurantModel(
        id: id,
        name: name,
        category: (doc['category'] ?? '').toString(),
        address: (doc['address'] ?? '').toString(),
        latitude: latitude,
        longitude: longitude,
        hours: (doc['hours'] ?? '').toString(),
        phone: (doc['phone'] ?? '').toString(),
        description: (doc['description'] ?? '').toString(),
        imageAsset: imageUrl,
        galleryAssets: imageUrl.isEmpty ? const [] : [imageUrl],
      );

      final index = restaurants.indexWhere((r) => r.id == id);
      if (index >= 0) {
        restaurants[index] = restaurant;
      } else {
        restaurants.add(restaurant);
      }

      if (id == activeOwnerRestaurantId) {
        ownerRestaurantName = restaurant.name;
        ownerRestaurantAddress = restaurant.address;
        ownerRestaurantBio = restaurant.description;
        if (restaurant.phone.isNotEmpty) ownerPhone = restaurant.phone;
      }
    }

    _applyDistanceSorting();
    notifyListeners();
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
    } else {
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

  // Notifikasi Pemilik Restoran diisi dari ulasan yang masuk.
  final List<OwnerNotificationModel> ownerNotifications = [];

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
      restaurants[idx].reviews.insert(
            0,
            ReviewModel(
              userName: userDisplayName,
              comment: comment,
              avatarAsset: '',
              rating: stars.toDouble(),
              createdAt: DateTime.now(),
            ),
          );
      ownerNotifications.insert(
        0,
        OwnerNotificationModel(
          menuName: restaurants[idx].name,
          userName: userDisplayName,
          stars: stars,
          avatarAsset: '',
        ),
      );
      _firebaseService.syncReviewToFirestore(
        targetId: restaurantId,
        userName: userDisplayName,
        comment: comment,
        stars: stars,
      );
      _firebaseService.triggerPushNotification(
        title: 'Ulasan Baru untuk ${restaurants[idx].name}',
        body: '$userDisplayName memberi $stars bintang: "$comment"',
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
      menus[idx].reviews.insert(
            0,
            ReviewModel(
              userName: userDisplayName,
              comment: comment,
              avatarAsset: '',
              rating: stars.toDouble(),
              createdAt: DateTime.now(),
            ),
          );
      ownerNotifications.insert(
        0,
        OwnerNotificationModel(
          menuName: menus[idx].name,
          userName: userDisplayName,
          stars: stars,
          avatarAsset: '',
        ),
      );
      _firebaseService.syncReviewToFirestore(
        targetId: menuId,
        userName: userDisplayName,
        comment: comment,
        stars: stars,
      );
      _firebaseService.triggerPushNotification(
        title: 'Ulasan Menu: ${menus[idx].name}',
        body: '$userDisplayName memberi $stars bintang!',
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
    menus.insert(
      0,
      MenuModel(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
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
      name: name,
      price: formattedPrice,
      description: description,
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
    lastAuthorizationError = null;
    notifyListeners();
    return true;
  }
}
