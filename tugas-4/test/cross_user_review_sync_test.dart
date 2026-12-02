import 'package:flutter_test/flutter_test.dart';
import 'package:kuliner_kita/data/services/firebase_hybrid_service.dart';
import 'package:kuliner_kita/ui/view_models/foodview_ui_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseHybridService.instance.resetForTesting();
  });

  test(
      'User B sees User A review after account switch, while personal review count stays isolated',
      () async {
    final stateA = FoodViewUiState();
    final regA = await stateA.registerUser(
      name: 'Andi Reviewer',
      username: 'andi_rev',
      email: 'andi@example.com',
      password: 'password123',
    );
    expect(regA.isSuccess, isTrue);

    stateA.restaurants.add(
      RestaurantModel(
        id: 'osm_node_101',
        name: 'Pallubasa Serigala',
        category: 'Nusantara',
        address: 'Jl. Serigala, Makassar',
        latitude: -5.1580,
        longitude: 119.4180,
        description: 'Pallubasa legendaris',
        imageAsset: '',
      ),
    );

    final submitRes = await stateA.submitRestaurantReview(
      'osm_node_101',
      5,
      'Kuahnya kental dan dagingnya empuk sekali!',
    );
    expect(submitRes.ok, isTrue);
    expect(stateA.userReviewCount, 1);

    await stateA.logoutUser();
    stateA.dispose();

    // Simulasi sesi/pengguna lain (User B) yang baru mendaftar akun baru
    final stateB = FoodViewUiState();
    stateB.restaurants.add(
      RestaurantModel(
        id: 'osm_node_101',
        name: 'Pallubasa Serigala',
        category: 'Nusantara',
        address: 'Jl. Serigala, Makassar',
        latitude: -5.1580,
        longitude: 119.4180,
        description: 'Pallubasa legendaris',
        imageAsset: '',
      ),
    );

    final regB = await stateB.registerUser(
      name: 'Siti Kuliner',
      username: 'siti_k',
      email: 'siti@example.com',
      password: 'password123',
    );
    expect(regB.isSuccess, isTrue);

    // Tunggu sinkronisasi setelah registrasi selesai
    await stateB.refreshFirestoreData();

    final restoForB =
        stateB.restaurants.firstWhere((r) => r.id == 'osm_node_101');
    expect(restoForB.reviews.length, 1);
    expect(restoForB.reviews.first.userName, 'Andi Reviewer');
    expect(
      restoForB.reviews.first.comment,
      'Kuahnya kental dan dagingnya empuk sekali!',
    );
    expect(restoForB.averageRating, 5.0);

    // Riwayat pribadi User B tetap 0 karena ulasan tersebut milik User A
    expect(stateB.userReviewCount, 0);
    stateB.dispose();
  });

  test(
      'canonical venue matching attaches review across different API IDs (Overpass vs Nominatim) within proximity',
      () async {
    final stateA = FoodViewUiState();
    await stateA.registerUser(
      name: 'Rizky',
      username: 'rizky99',
      email: 'rizky@example.com',
      password: 'password123',
    );

    stateA.restaurants.add(
      RestaurantModel(
        id: 'osm_node_55555',
        name: 'Warung Coto Nusantara',
        category: 'Coto',
        address: 'Jl. Nusantara No. 32',
        latitude: -5.1342,
        longitude: 119.4035,
        description: 'Coto Makassar asli',
        imageAsset: '',
      ),
    );

    final res = await stateA.submitRestaurantReview(
      'osm_node_55555',
      4,
      'Bumbu kacangnya mantap!',
    );
    expect(res.ok, isTrue);
    await stateA.logoutUser();
    stateA.dispose();

    // Perangkat User B memuat tempat yang sama lewat Nominatim fallback (`nom_*`)
    // plus cabang lain dengan nama mirip namun jarak > 5 km.
    final stateB = FoodViewUiState();
    stateB.restaurants.addAll([
      RestaurantModel(
        id: 'nom_998877',
        name: 'Warung Coto Nusantara!',
        category: 'Restoran',
        address: 'Jl. Nusantara, Makassar',
        latitude: -5.1345,
        longitude: 119.4037,
        description: '',
        imageAsset: '',
      ),
      RestaurantModel(
        id: 'nom_far_branch',
        name: 'Warung Coto Nusantara',
        category: 'Restoran',
        address: 'Cabang Jauh',
        latitude: -5.2100, // > 8 km away
        longitude: 119.4800,
        description: '',
        imageAsset: '',
      ),
    ]);

    await stateB.refreshFirestoreData();

    final nearbyMatch =
        stateB.restaurants.firstWhere((r) => r.id == 'nom_998877');
    final farBranch =
        stateB.restaurants.firstWhere((r) => r.id == 'nom_far_branch');

    expect(nearbyMatch.reviews.length, 1);
    expect(nearbyMatch.reviews.first.comment, 'Bumbu kacangnya mantap!');
    expect(farBranch.reviews, isEmpty);
    stateB.dispose();
  });
}
