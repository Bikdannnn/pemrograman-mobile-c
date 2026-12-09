import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/advanced_dart/api_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import 'user_auth_screen.dart';
import 'user_menu_detail_screen.dart';

/// Layar Detail Restoran Modern:
/// - Peta OpenStreetMap Live dengan pin hijau tua, tombol Back & Favorite melayang, dan tombol "Lihat di Maps"
/// - Header info restoran: judul hijau tua bold, badge rating peach, pill jam buka, alamat & telepon
/// - Segmented Pill Tab Bar: `Menu`, `Tentang`, `Ulasan (N)`
class UserRestaurantDetailScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  const UserRestaurantDetailScreen({
    super.key,
    required this.restaurant,
  });

  @override
  State<UserRestaurantDetailScreen> createState() =>
      _UserRestaurantDetailScreenState();
}

class _UserRestaurantDetailScreenState
    extends State<UserRestaurantDetailScreen> {
  int _selectedTab = 0; // 0 = Menu, 1 = Tentang, 2 = Ulasan
  final TextEditingController _menuSearchController = TextEditingController();
  final TextEditingController _reviewController = TextEditingController();
  int _selectedStars = 0;
  bool _showReviewValidationError = false;
  bool _isSubmittingReview = false;

  @override
  void dispose() {
    _menuSearchController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<bool> _ensureLoggedIn(FoodViewUiState state) async {
    if (state.isUserLoggedIn) return true;
    final goLogin = await FoodViewDialogs.showLoginRequiredDialog(context);
    if (goLogin && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const UserAuthScreen()),
      );
    }
    return false;
  }

  Future<void> _submitReview(
    FoodViewUiState state,
    RestaurantModel restaurant,
  ) async {
    if (_isSubmittingReview) return;
    if (!await _ensureLoggedIn(state)) return;

    final comment = _reviewController.text.trim();
    if (comment.isEmpty || _selectedStars == 0) {
      setState(() => _showReviewValidationError = true);
      return;
    }

    setState(() {
      _showReviewValidationError = false;
      _isSubmittingReview = true;
    });

    final result = await state.submitRestaurantReview(
      restaurant.id,
      _selectedStars,
      comment,
    );

    if (!mounted) return;
    setState(() => _isSubmittingReview = false);

    if (!result.ok) {
      await FoodViewDialogs.showStatusPopup(
        context,
        message: result.errorMessage ?? 'Gagal mengirim ulasan.',
      );
      return;
    }

    _reviewController.clear();
    setState(() => _selectedStars = 0);

    if (mounted) {
      await FoodViewDialogs.showStatusPopup(
        context,
        message: 'Berhasil Terkirim!',
      );
    }
  }

  String _starLabel(int stars) {
    return switch (stars) {
      5 => 'Sangat Enak!',
      4 => 'Enak!',
      3 => 'Cukup Baik',
      2 => 'Kurang',
      1 => 'Perlu Perbaikan',
      _ => 'Pilih Bintang',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final restaurant = state.restaurants.firstWhere(
      (r) => r.id == widget.restaurant.id,
      orElse: () => widget.restaurant,
    );

    final restaurantMenus = state.getMenusForRestaurant(restaurant);
    final menuQuery = _menuSearchController.text.trim().toLowerCase();
    final filteredMenus = restaurantMenus.where((m) {
      if (menuQuery.isEmpty) return true;
      return m.name.toLowerCase().contains(menuQuery) ||
          m.description.toLowerCase().contains(menuQuery);
    }).toList();

    final (:average, :totalCount, starCounts: _) = calculateRatingSummary(
      restaurant.reviews.map((e) => e.rating),
    );

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Peta OpenStreetMap Live dengan tombol Back & Favorit melayang
              FoodViewMapCard(
                restaurantName: restaurant.name,
                address: restaurant.address,
                latitude: restaurant.latitude,
                longitude: restaurant.longitude,
                height: 230,
                topLeftOverlay: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.subtle,
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                topRightOverlay: FoodViewFavoriteButton(
                  isFavorite: restaurant.isFavorite,
                  onTap: () async {
                    if (!await _ensureLoggedIn(state)) return;
                    state.toggleRestaurantFavorite(restaurant.id);
                  },
                ),
              ),

              // Bagian Info Restoran (Permukaan Putih Bersih)
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreen,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Badge Rating Peach + Jumlah Ulasan
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softPeach,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: AppColors.starYellow,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                average > 0 ? average.toStringAsFixed(1) : '-',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.warmBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            totalCount > 0
                                ? '$totalCount ulasan'
                                : (restaurant.category.isNotEmpty
                                    ? restaurant.category
                                    : 'Belum ada ulasan'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (restaurant.hours.isNotEmpty || restaurant.is24Hours) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.greenOnline,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Buka',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '• ${restaurant.hours.isNotEmpty ? restaurant.hours : '24 Jam'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    if (restaurant.address.isNotEmpty)
                      _infoRow(Icons.location_on_outlined, restaurant.address),
                    if (restaurant.phone.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _infoRow(Icons.phone_outlined, restaurant.phone),
                    ],

                    if (restaurant.galleryAssets.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 120,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: restaurant.galleryAssets.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            return FoodViewUniversalImage(
                              imagePath: restaurant.galleryAssets[index],
                              width: 150,
                              height: 120,
                              borderRadius: BorderRadius.circular(14),
                            );
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Segmented Pill Tab Bar: Menu | Tentang | Ulasan
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.segmentedBg,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SegmentedTabButton(
                              label: 'Menu (${restaurantMenus.length})',
                              selected: _selectedTab == 0,
                              onTap: () => setState(() => _selectedTab = 0),
                            ),
                          ),
                          Expanded(
                            child: _SegmentedTabButton(
                              label: 'Tentang',
                              selected: _selectedTab == 1,
                              onTap: () => setState(() => _selectedTab = 1),
                            ),
                          ),
                          Expanded(
                            child: _SegmentedTabButton(
                              label: 'Ulasan (${restaurant.reviews.length})',
                              selected: _selectedTab == 2,
                              onTap: () => setState(() => _selectedTab = 2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Konten Tab
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: switch (_selectedTab) {
                  0 => _buildMenuTab(filteredMenus),
                  1 => _buildTentangTab(restaurant),
                  _ => _buildUlasanTab(state, restaurant),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: AppColors.primaryGreen),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTab(List<MenuModel> menus) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FoodViewSearchBar(
          controller: _menuSearchController,
          hintText: 'Cari menu di ${widget.restaurant.name}...',
          showFilterIcon: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        if (menus.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: const Center(
              child: Text(
                'Belum ada menu untuk restoran ini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textGray),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: menus.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.86,
            ),
            itemBuilder: (context, index) {
              final m = menus[index];
              return FoodViewRestaurantMenuGridCard(
                name: m.name,
                imageAsset: m.networkImageUrl ?? m.imageAsset,
                rating: m.averageRating,
                reviewerCount: m.reviewerCount,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UserMenuDetailScreen(menu: m),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  Widget _buildTentangTab(RestaurantModel restaurant) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 15,
                color: AppColors.warmBrown,
              ),
              SizedBox(width: 6),
              Text(
                'PROFIL GERAI',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.warmBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            restaurant.name,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            restaurant.description.isNotEmpty
                ? restaurant.description
                : '${restaurant.name} berlokasi di ${restaurant.address}.',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (restaurant.category.isNotEmpty)
                _InfoBadgeChip(
                  icon: Icons.restaurant_menu_rounded,
                  label: restaurant.category,
                ),
              if (restaurant.distanceTag.isNotEmpty)
                _InfoBadgeChip(
                  icon: Icons.near_me_rounded,
                  label: 'Jarak: ${restaurant.distanceTag}',
                ),
              if (restaurant.priceTag.isNotEmpty)
                _InfoBadgeChip(
                  icon: Icons.payments_outlined,
                  label: restaurant.priceTag,
                ),
              if (restaurant.is24Hours)
                const _InfoBadgeChip(
                  icon: Icons.schedule_rounded,
                  label: 'Buka 24 Jam',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUlasanTab(
    FoodViewUiState state,
    RestaurantModel restaurant,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Card Beri Penilaian & Ulasan
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Beri Penilaian & Ulasan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  Text(
                    _starLabel(_selectedStars),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warmBrown,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Pernah berkunjung ke sini? Bantu sesama penikmat kuliner dengan pengalaman jujur Anda.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.softSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: FoodViewInteractiveStars(
                  selectedStars: _selectedStars,
                  onStarSelected: (s) => setState(() => _selectedStars = s),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 105,
                decoration: BoxDecoration(
                  color: AppColors.softSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: TextField(
                  controller: _reviewController,
                  maxLines: 4,
                  onChanged: (_) {
                    if (_showReviewValidationError) {
                      setState(() => _showReviewValidationError = false);
                    } else {
                      setState(() {});
                    }
                  },
                  style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: _showReviewValidationError
                        ? '*wajib diisi'
                        : 'Bagikan pengalaman kuliner Anda di ${restaurant.name}...',
                    hintStyle: TextStyle(
                      fontSize: 11.5,
                      color: _showReviewValidationError
                          ? AppColors.errorRed
                          : AppColors.textGray,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FoodViewPrimaryButton(
                text: 'Kirim Ulasan',
                leadingIcon: Icons.send_rounded,
                height: 44,
                onPressed: () => _submitReview(state, restaurant),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ulasan Pelanggan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryGreen,
              ),
            ),
            Text(
              '${restaurant.reviews.length} ulasan',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (restaurant.reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: const Text(
              'Belum ada ulasan. Jadilah yang pertama memberi ulasan!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          )
        else
          for (final rev in restaurant.reviews)
            FoodViewReviewCommentTile(
              userName: rev.userName,
              comment: rev.comment,
              avatarAsset: rev.avatarAsset,
              rating: rev.rating,
            ),
      ],
    );
  }
}

class _SegmentedTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentedTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _InfoBadgeChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoBadgeChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.softSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.primaryGreen),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }
}
