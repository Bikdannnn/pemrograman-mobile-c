import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/location_service.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import 'user_auth_screen.dart';
import 'user_location_picker_screen.dart';
import 'user_restaurant_detail_screen.dart';
import 'user_search_screen.dart';

/// Layar Beranda USER dengan design system modern:
/// - Top bar FoodView + avatar profil
/// - Hero card hijau tua rounded (`#183A1D`) berisi badge lokasi GPS, sapaan, dan search bar pill + filter
/// - Chip kategori horizontal (`Semua`, `Nasi`, `Seafood`, `Ayam`, `Mie`, `Minuman`)
/// - Daftar kartu restoran modern berdasarkan data nyata OpenStreetMap / Foursquare / Firestore
class UserHomeScreen extends StatefulWidget {
  final VoidCallback? onOpenFavoritku;

  const UserHomeScreen({
    super.key,
    this.onOpenFavoritku,
  });

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  FoodViewFilterSelection _activeFilter = const FoodViewFilterSelection();
  String _selectedCategory = 'Semua';

  static const List<(String, IconData)> _categories = [
    ('Semua', Icons.restaurant_rounded),
    ('Nasi', Icons.rice_bowl_rounded),
    ('Seafood', Icons.set_meal_rounded),
    ('Ayam', Icons.lunch_dining_rounded),
    ('Mie', Icons.ramen_dining_rounded),
    ('Minuman', Icons.local_cafe_rounded),
  ];

  void _openFilterDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: FoodViewFilterCard(
          initialSelection: _activeFilter,
          onApply: (selection) {
            Navigator.of(ctx).pop();
            setState(() => _activeFilter = selection);
            FoodViewDialogs.showStatusPopup(
              context,
              message: 'Filter diterapkan',
            );
            Future.delayed(const Duration(milliseconds: 1350), () {
              if (!mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UserSearchScreen(
                    initialFilter: selection,
                  ),
                ),
              );
            });
          },
        ),
      ),
    );
  }

  void _openSearch({String? category}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserSearchScreen(
          initialCategory: category,
          initialFilter: _activeFilter,
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(FoodViewUiState state, String restaurantId) async {
    if (!state.isUserLoggedIn) {
      final goLogin = await FoodViewDialogs.showLoginRequiredDialog(context);
      if (goLogin && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const UserAuthScreen()),
        );
      }
      return;
    }
    state.toggleRestaurantFavorite(restaurantId);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final allFeed = state.closestFeedRestaurants;
    final rekomendasiList = _selectedCategory == 'Semua'
        ? allFeed
        : allFeed.where((r) {
            final q = _selectedCategory.toLowerCase();
            return r.categoryTags.any((t) => t.toLowerCase() == q) ||
                r.category.toLowerCase().contains(q) ||
                r.name.toLowerCase().contains(q);
          }).toList();

    return RefreshIndicator(
      color: AppColors.primaryOrange,
      onRefresh: () async {
        await state.refreshLocation();
        await Future.wait([
          state.fetchAggregatedMultiApiData(),
          state.refreshFirestoreData(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Brand Bar (FoodView Beranda)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.softSage,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      size: 20,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FoodView',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          'Beranda',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onOpenFavoritku,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.subtle,
                      ),
                      child: Icon(
                        state.isUserLoggedIn
                            ? Icons.favorite_rounded
                            : Icons.person_outline_rounded,
                        size: 19,
                        color: state.isUserLoggedIn
                            ? AppColors.primaryOrange
                            : AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Hero Header Card Hijau Tua Rounded (#183A1D)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryGreen,
                      AppColors.primaryGreenLight,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.floating,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pill Lokasi GPS Interaktif (ketuk untuk pilih lokasi manual)
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UserLocationPickerScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightGreenPill.withAlpha(235),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.near_me_rounded,
                              size: 12,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Lokasi Anda: ${state.currentAreaName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 14,
                              color: AppColors.primaryGreen,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Selamat Datang!',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Temukan kuliner autentik & ulasan terpercaya di sekitarmu',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withAlpha(210),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FoodViewSearchBar(
                      readOnly: true,
                      hasActiveFilter: !_activeFilter.isEmpty,
                      onTap: () => _openSearch(),
                      onFilterTap: _openFilterDialog,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Horizontal Category Filter Chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final (label, icon) = _categories[idx];
                  final selected = _selectedCategory == label;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = label),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.lightGreenPill : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryGreen.withAlpha(60)
                              : AppColors.borderGray.withAlpha(120),
                        ),
                        boxShadow: selected ? null : AppShadows.subtle,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 14,
                            color: selected
                                ? AppColors.primaryGreen
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                              color: selected
                                  ? AppColors.primaryGreen
                                  : AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Section Header: Rekomendasi Terdekat + Pill TERDEKAT
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Rekomendasi Terdekat',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softPeach,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'TERDEKAT',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: AppColors.warmBrown,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  const Icon(
                    Icons.my_location_rounded,
                    size: 12.5,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      state.userLatitude != null && state.userLongitude != null
                          ? 'Diurutkan otomatis berdasarkan GPS Anda '
                              '(${state.userLatitude!.toStringAsFixed(4)}, '
                              '${state.userLongitude!.toStringAsFixed(4)})'
                          : 'Diurutkan otomatis di sekitar ${state.currentAreaName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Daftar Restoran Terdekat (Data Nyata)
            if (state.isLoadingAggregator)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: const [
                    FoodViewRestaurantSkeletonCard(),
                    FoodViewRestaurantSkeletonCard(),
                    FoodViewRestaurantSkeletonCard(),
                  ],
                ),
              )
            else if (rekomendasiList.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.store_mall_directory_outlined,
                        size: 38,
                        color: AppColors.textGray,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedCategory == 'Semua'
                            ? 'Belum ada restoran terdekat yang terdeteksi.\nTarik ke bawah untuk memuat ulang.'
                            : 'Belum ada restoran untuk kategori "$_selectedCategory".',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (final r in rekomendasiList)
                      FoodViewModernRestaurantCard(
                        name: r.name,
                        category: r.category,
                        address: r.address,
                        imageAsset: r.imageAsset,
                        distanceText: r.distanceFromUser != null
                            ? LocationService.formatDistance(r.distanceFromUser!)
                            : r.distanceTag,
                        hoursText: r.hours.isNotEmpty
                            ? 'Buka • ${r.hours}'
                            : (r.is24Hours ? 'Buka 24 Jam' : ''),
                        priceText: r.priceTag,
                        rating: r.averageRating,
                        reviewCount: r.reviews.length,
                        isFavorite: r.isFavorite,
                        onFavoriteTap: () => _toggleFavorite(state, r.id),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserRestaurantDetailScreen(
                                restaurant: r,
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 6),
                    FoodViewPrimaryButton(
                      text: 'Lihat Semua Restoran',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: () => _openSearch(
                        category:
                            _selectedCategory == 'Semua' ? null : _selectedCategory,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.arrow_downward_rounded,
                          size: 13,
                          color: AppColors.textGray,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tarik ke bawah untuk refresh • Menampilkan ${rekomendasiList.length} dari ${state.restaurants.length} restoran',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
