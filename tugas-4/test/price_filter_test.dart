import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuliner_kita/core/utils/price_range_helper.dart';
import 'package:kuliner_kita/data/services/firebase_hybrid_service.dart';
import 'package:kuliner_kita/ui/components/foodview_filter_dialog.dart';
import 'package:kuliner_kita/ui/screens/user/user_search_screen.dart';
import 'package:kuliner_kita/ui/view_models/foodview_ui_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseHybridService.instance.resetForTesting();
  });

  group('PriceRangeHelper', () {
    test('parses rupiah strings and maps to accurate filter buckets', () {
      expect(PriceRangeHelper.parseRupiah('Rp18.000'), 18000);
      expect(PriceRangeHelper.parseRupiah('Rp 45.000'), 45000);
      expect(PriceRangeHelper.parseRupiah('Rp125.000'), 125000);

      expect(
        PriceRangeHelper.bucketForAmount(18000),
        PriceRangeHelper.budget,
      );
      expect(
        PriceRangeHelper.bucketForAmount(25000),
        PriceRangeHelper.midRange,
      );
      expect(
        PriceRangeHelper.bucketForAmount(100000),
        PriceRangeHelper.midRange,
      );
      expect(
        PriceRangeHelper.bucketForAmount(125000),
        PriceRangeHelper.premium,
      );
    });

    test('infers priceTag from menu averages and venue name/category', () {
      expect(
        PriceRangeHelper.inferForVenue(
          name: 'Warung Bakso Mas Budi',
          category: 'Bakso & Soto',
        ),
        PriceRangeHelper.budget,
      );
      expect(
        PriceRangeHelper.inferForVenue(
          name: 'Kopi Kenangan Senja',
          category: 'Cafe',
        ),
        PriceRangeHelper.midRange,
      );
      expect(
        PriceRangeHelper.inferForVenue(
          name: 'Grand Steakhouse',
          category: 'Steak & Grill',
        ),
        PriceRangeHelper.premium,
      );

      // Menu prices override name/category inference when available
      expect(
        PriceRangeHelper.inferForVenue(
          name: 'Warung Spesial',
          category: 'Warung',
          menuPrices: const ['Rp45.000', 'Rp55.000'],
        ),
        PriceRangeHelper.midRange,
      );
    });

    test('matchesMenuFilter evaluates menu prices accurately', () {
      expect(
        PriceRangeHelper.matchesMenuFilter(PriceRangeHelper.budget, 'Rp15.000'),
        isTrue,
      );
      expect(
        PriceRangeHelper.matchesMenuFilter(
          PriceRangeHelper.budget,
          'Rp45.000',
        ),
        isFalse,
      );
      expect(
        PriceRangeHelper.matchesMenuFilter(
          PriceRangeHelper.midRange,
          'Rp45.000',
        ),
        isTrue,
      );
      expect(
        PriceRangeHelper.matchesMenuFilter(
          PriceRangeHelper.premium,
          'Rp150.000',
        ),
        isTrue,
      );
    });
  });

  group('UserSearchScreen Price Filter', () {
    testWidgets('filters restaurants and menus by all three price ranges', (
      WidgetTester tester,
    ) async {
      final state = FoodViewUiState();
      state.restaurants = [
        RestaurantModel(
          id: 'r_budget',
          name: 'Warung Coto Samata',
          category: 'Warung Tradisional',
          address: 'Jl. Samata',
          latitude: -5.20,
          longitude: 119.49,
          description: 'Coto hemat',
          imageAsset: '',
          priceTag: '', // Empty priceTag should still infer <Rp25.000
        ),
        RestaurantModel(
          id: 'r_mid',
          name: 'Resto Nusantara',
          category: 'Restoran',
          address: 'Jl. Pettarani',
          latitude: -5.16,
          longitude: 119.43,
          description: 'Resto keluarga',
          imageAsset: '',
          priceTag: PriceRangeHelper.midRange,
        ),
        RestaurantModel(
          id: 'r_prem',
          name: 'Claro Fine Steakhouse',
          category: 'Steakhouse',
          address: 'Jl. AP Pettarani',
          latitude: -5.16,
          longitude: 119.44,
          description: 'Steak premium',
          imageAsset: '',
          priceTag: '', // Empty priceTag should infer >Rp100.000
        ),
      ];
      state.menus = [
        MenuModel(
          id: 'm_budget',
          restaurantId: 'r_budget',
          name: 'Coto Biasa',
          price: 'Rp18.000',
          description: 'Porsi hemat',
          imageAsset: '',
          restaurantName: 'Warung Coto Samata',
        ),
        MenuModel(
          id: 'm_mid',
          restaurantId: 'r_mid',
          name: 'Ayam Bakar Spesial',
          price: 'Rp45.000',
          description: 'Porsi sedang',
          imageAsset: '',
          restaurantName: 'Resto Nusantara',
        ),
        MenuModel(
          id: 'm_prem',
          restaurantId: 'r_prem',
          name: 'Wagyu Ribeye',
          price: 'Rp185.000',
          description: 'Steak impor',
          imageAsset: '',
          restaurantName: 'Claro Fine Steakhouse',
        ),
      ];

      Future<void> pumpWithFilter(String price) async {
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: state,
            child: MaterialApp(
              home: UserSearchScreen(
                key: ValueKey(price),
                initialFilter: FoodViewFilterSelection(price: price),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpWithFilter(PriceRangeHelper.budget);
      expect(find.text('Warung Coto Samata'), findsAtLeastNWidgets(1));
      expect(find.text('Coto Biasa'), findsOneWidget);
      expect(find.text('Resto Nusantara'), findsNothing);
      expect(find.text('Claro Fine Steakhouse'), findsNothing);

      await pumpWithFilter(PriceRangeHelper.midRange);
      expect(find.text('Resto Nusantara'), findsAtLeastNWidgets(1));
      expect(find.text('Ayam Bakar Spesial'), findsOneWidget);
      expect(find.text('Warung Coto Samata'), findsNothing);
      expect(find.text('Claro Fine Steakhouse'), findsNothing);

      await pumpWithFilter(PriceRangeHelper.premium);
      expect(find.text('Claro Fine Steakhouse'), findsAtLeastNWidgets(1));
      expect(find.text('Wagyu Ribeye'), findsOneWidget);
      expect(find.text('Warung Coto Samata'), findsNothing);
      expect(find.text('Resto Nusantara'), findsNothing);
    });

    test('saveOwnerRestaurant preserves priceTag and owner menu CRUD works',
        () async {
      final state = FoodViewUiState();
      final regRes = await state.registerOwner(
        fullName: 'Atik Rosdalinah',
        email: 'owner.test@example.com',
        phone: '081234567890',
        password: 'password123',
        restaurantName: 'Warung Bu Atik',
        restaurantAddress: 'Jl. Samata',
        legalFileName: 'izin-usaha.jpg',
      );
      expect(regRes.isSuccess, isTrue);

      final saveRes = await state.saveOwnerRestaurant(
        name: 'Warung Bu Atik',
        category: 'Warung Makan',
        address: 'Jl. Samata',
        latitude: -5.20,
        longitude: 119.49,
        hours: '08:00 - 22:00',
        phone: '081234567890',
        description: 'Masakan rumahan',
        imageUrl: '',
        priceTag: PriceRangeHelper.budget,
      );
      expect(saveRes.saved, isTrue);

      final resto = state.restaurants.firstWhere(
        (r) => r.id == state.activeOwnerRestaurantId,
      );
      expect(resto.priceTag, PriceRangeHelper.budget);

      expect(
        state.addOwnerMenu(
          name: 'Nasi Goreng Bu Atik',
          price: '18000',
          description: 'Porsi kenyang',
        ),
        isTrue,
      );
      final menu = state.menus.firstWhere(
        (m) => m.name == 'Nasi Goreng Bu Atik',
      );
      expect(
        state.updateOwnerMenu(
          id: menu.id,
          name: 'Nasi Goreng Spesial',
          price: '20000',
          description: 'Tambah telur',
        ),
        isTrue,
      );
      expect(state.deleteOwnerMenu(menu.id), isTrue);
    });

    test(
        'owner restaurant and menus persist across simulated app restart and stay in feed',
        () async {
      final state = FoodViewUiState();
      final regRes = await state.registerOwner(
        fullName: 'Atik Rosdalinah',
        email: 'atik.persist@example.com',
        phone: '081234567890',
        password: 'password123',
        restaurantName: 'Warung Bu Atik',
        restaurantAddress: 'Jl. Samata',
        legalFileName: 'izin-usaha.jpg',
      );
      expect(regRes.isSuccess, isTrue);

      await state.saveOwnerRestaurant(
        name: 'Warung Bu Atik',
        category: 'Warung Makan',
        address: 'Jl. Samata',
        latitude: -5.2035,
        longitude: 119.4932,
        hours: '08:00 - 22:00',
        phone: '081234567890',
        description: 'Masakan rumahan',
        imageUrl: '',
        priceTag: PriceRangeHelper.budget,
      );
      state.addOwnerMenu(
        name: 'Ayam Rica Bu Atik',
        price: '22000',
        description: 'Pedas nikmat',
      );

      // Tunggu penyimpanan async ke SharedPreferences selesai
      await Future<void>.delayed(const Duration(milliseconds: 80));

      // Simulasi tutup & buka ulang aplikasi dengan instance baru
      final reopenedState = FoodViewUiState();
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(reopenedState.isOwnerLoggedIn, isTrue);
      final restoredResto = reopenedState.restaurants.firstWhere(
        (r) => r.name == 'Warung Bu Atik',
      );
      expect(restoredResto.category, 'Warung Makan');
      expect(restoredResto.hours, '08:00 - 22:00');
      expect(restoredResto.priceTag, PriceRangeHelper.budget);
      expect(
        reopenedState.menus.any((m) => m.name == 'Ayam Rica Bu Atik'),
        isTrue,
      );
      expect(
        reopenedState.closestFeedRestaurants.any((r) => r.name == 'Warung Bu Atik'),
        isTrue,
      );
    });
  });
}
