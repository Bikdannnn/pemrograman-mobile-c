import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/firebase_hybrid_service.dart';
import '../../../data/services/local_notification_service.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import '../owner/owner_auth_screen.dart';
import 'user_auth_screen.dart';
import 'user_menu_detail_screen.dart';
import 'user_restaurant_detail_screen.dart';

/// Layar Profil USER sesuai `USER.svg`:
/// - Jika belum login (Guest): Menampilkan ikon placeholder abu-abu, `"Masuk ke Akun Anda"`, dan tombol oranye `"Masuk"`.
/// - Jika sudah login (`Gibran Nur Saleh`): Menampilkan avatar bulat, `"@gibnurshl ✏️"`, `"Telah Mereview Sebanyak 100 Rumah Makan"`,
///   dan 3 menu navigasi:
///   1. `Favoritku` -> membuka `UserFavoritkuScreen` (setiap menu/restoran membuka detail spesifik masing-masing!)
///   2. `Riwayat Review` -> membuka `UserRiwayatReviewScreen` (setiap restoran membuka detail riwayat spesifik masing-masing!)
///   3. `Pengaturan` -> membuka `FoodViewSettingsScreen`
class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.isUserLoggedIn) {
      return Column(
        children: [
          // Top Brand Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.softSage,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.restaurant_menu_rounded,
                    size: 19,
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
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        'Profil',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 34, 24, 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: AppColors.softSage,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: AppShadows.subtle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 40,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Masuk ke Akun Anda',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 210,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UserAuthScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Masuk',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OwnerAuthScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Masuk sebagai Pemilik Usaha',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warmBrown,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.warmBrown,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      );
    }

    final favCount = state.menus.where((m) => m.isFavorite).length +
        state.restaurants.where((r) => r.isFavorite).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Profil Pengguna
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 9,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'FOODVIEW ID',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Profil Pengguna',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
                SizedBox(width: 64),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Kartu Profil Utama
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.softSage,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryGreen.withAlpha(45),
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 46,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  state.userDisplayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      state.userHandle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.edit_rounded,
                      size: 13.5,
                      color: AppColors.textGray,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Banner Stat Review (Krem Hangat)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.splashCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.creamBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Telah Mereview Sebanyak ${state.userReviewCount} Rumah Makan',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Pill Role + Email + Auth Source
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softSage,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '• ${state.currentUserRole.displayLabel}'
                    '${state.userEmail.isNotEmpty ? ' • ${state.userEmail}' : ''}'
                    ' • ${state.isFirebaseConnected ? 'Firebase Auth' : 'Local Auth'}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'MENU UTAMA',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: AppColors.textMuted,
              ),
            ),
          ),
          _ProfileMenuRow(
            icon: Icons.favorite_rounded,
            iconBg: AppColors.softSage,
            iconColor: AppColors.primaryGreen,
            label: 'Favoritku',
            subtitle: 'Daftar menu & restoran yang telah disimpan',
            badgeText: favCount > 0 ? '$favCount Item' : null,
            badgeBg: AppColors.lightGreenPill,
            badgeColor: AppColors.primaryGreen,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const UserFavoritkuScreen()),
              );
            },
          ),
          _ProfileMenuRow(
            icon: Icons.history_rounded,
            iconBg: AppColors.softPeach,
            iconColor: AppColors.darkOrange,
            label: 'Riwayat Review',
            subtitle: 'Semua ulasan kuliner yang pernah Anda kirim',
            badgeText: state.userReviewCount > 0
                ? '${state.userReviewCount} Ulasan'
                : null,
            badgeBg: AppColors.softPeach,
            badgeColor: AppColors.warmBrown,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const UserRiwayatReviewScreen(),
                ),
              );
            },
          ),
          _ProfileMenuRow(
            icon: Icons.settings_outlined,
            iconBg: AppColors.softSurface,
            iconColor: AppColors.textDark,
            label: 'Pengaturan',
            subtitle: 'Privasi, notifikasi, bahasa & akun',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FoodViewSettingsScreen(isOwner: false),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String subtitle;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _ProfileMenuRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    this.badgeText,
    this.badgeBg,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 21, color: iconColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (badgeText != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg ?? AppColors.softSage,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badgeText!,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor ?? AppColors.primaryGreen,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Layar `Favoritku` dengan Tab `Menu` & `Restoran` sesuai `USER.svg`:
/// Mengetuk menu atau restoran favorit mana pun akan membuka halaman detail item yang dipilih!
class UserFavoritkuScreen extends StatefulWidget {
  const UserFavoritkuScreen({super.key});

  @override
  State<UserFavoritkuScreen> createState() => _UserFavoritkuScreenState();
}

class _UserFavoritkuScreenState extends State<UserFavoritkuScreen> {
  int _selectedTab = 0; // 0 = Menu, 1 = Restoran
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final query = _searchController.text.trim().toLowerCase();

    final favMenus = state.menus.where((m) => m.isFavorite).where((m) {
      if (query.isEmpty) return true;
      return m.name.toLowerCase().contains(query) ||
          m.restaurantName.toLowerCase().contains(query);
    }).toList();

    final favRestaurants = state.restaurants.where((r) => r.isFavorite).where((r) {
      if (query.isEmpty) return true;
      return r.name.toLowerCase().contains(query) ||
          r.category.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _UserSubpageHeader(
              eyebrow: 'PROFIL PENGGUNA',
              title: 'Favoritku',
              icon: Icons.favorite_rounded,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
              child: FoodViewSearchBar(
                controller: _searchController,
                hintText: 'Cari di favoritku...',
                showFilterIcon: false,
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Segmented Pill Tabs: Menu | Restoran
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.segmentedBg,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 0),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _selectedTab == 0
                                ? AppColors.primaryGreen
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Text(
                            'Menu (${favMenus.length})',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _selectedTab == 0
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: _selectedTab == 0
                                  ? Colors.white
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 1),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _selectedTab == 1
                                ? AppColors.primaryGreen
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Text(
                            'Restoran (${favRestaurants.length})',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _selectedTab == 1
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: _selectedTab == 1
                                  ? Colors.white
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: _selectedTab == 0
                  ? ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: favMenus.length,
                      itemBuilder: (context, index) {
                        final m = favMenus[index];
                        return FoodViewFavoriteMenuDetailCard(
                          restaurantName: m.restaurantName,
                          restaurantCategory: m.restaurantCategory,
                          ratingText: m.averageRating > 0
                              ? m.averageRating.toStringAsFixed(1)
                              : '',
                          menuName: m.name,
                          description: m.description,
                          price: m.price,
                          imageAsset: m.networkImageUrl ?? m.imageAsset,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => UserMenuDetailScreen(menu: m),
                              ),
                            );
                          },
                        );
                      },
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: favRestaurants.length,
                      itemBuilder: (context, index) {
                        final r = favRestaurants[index];
                        return FoodViewFavoriteRestaurantCard(
                          name: r.name,
                          category: r.category,
                          address: r.address,
                          imageAsset: r.imageAsset,
                          onRemoveFavorite: () =>
                              state.toggleRestaurantFavorite(r.id),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    UserRestaurantDetailScreen(restaurant: r),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Layar `Riwayat Review` sesuai `USER.svg`:
/// Mengetuk tombol `"Lihat"` pada restoran mana pun akan membuka detail riwayat review restoran tersebut!
class UserRiwayatReviewScreen extends StatefulWidget {
  const UserRiwayatReviewScreen({super.key});

  @override
  State<UserRiwayatReviewScreen> createState() =>
      _UserRiwayatReviewScreenState();
}

class _UserRiwayatReviewScreenState extends State<UserRiwayatReviewScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final query = _searchController.text.trim().toLowerCase();

    // Hanya restoran yang benar-benar pernah direview pengguna aktif.
    final reviewedRestaurants = !state.isUserLoggedIn
        ? <RestaurantModel>[]
        : state.restaurants
            .where((r) => r.reviews.any(state.isReviewByCurrentUser))
            .toList();

    bool matches(RestaurantModel r) =>
        query.isEmpty ||
        r.name.toLowerCase().contains(query) ||
        r.category.toLowerCase().contains(query);

    bool isReviewedToday(RestaurantModel r) {
      final now = DateTime.now();
      return r.reviews
          .where(state.isReviewByCurrentUser)
          .map((rev) => rev.createdAt)
          .whereType<DateTime>()
          .any(
            (d) =>
                d.year == now.year && d.month == now.month && d.day == now.day,
          );
    }

    final todayRestaurants = reviewedRestaurants
        .where(isReviewedToday)
        .where(matches)
        .toList();
    final earlierRestaurants = reviewedRestaurants
        .where((r) => !isReviewedToday(r))
        .where(matches)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _UserSubpageHeader(
              eyebrow: 'PROFIL PENGGUNA',
              title: 'Riwayat Review',
              icon: Icons.history_rounded,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
              child: FoodViewSearchBar(
                controller: _searchController,
                hintText: 'Cari riwayat review...',
                showFilterIcon: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: todayRestaurants.isEmpty && earlierRestaurants.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: AppShadows.card,
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 38,
                                color: AppColors.textGray,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada riwayat review.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      children: [
                        const Text(
                          'Riwayat',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (todayRestaurants.isNotEmpty) ...[
                          const Text(
                            'Hari Ini',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final r in todayRestaurants)
                            FoodViewRiwayatRestaurantCard(
                              name: r.name,
                              category: r.category,
                              address: r.address,
                              imageAsset: r.imageAsset,
                              onViewTap: () => _openDetail(context, r),
                            ),
                        ],
                        const SizedBox(height: 6),
                        if (earlierRestaurants.isNotEmpty) ...[
                          const Text(
                            'Sebelumnya',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final r in earlierRestaurants)
                            FoodViewRiwayatRestaurantCard(
                              name: r.name,
                              category: r.category,
                              address: r.address,
                              imageAsset: r.imageAsset,
                              onViewTap: () => _openDetail(context, r),
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, RestaurantModel restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserRiwayatDetailScreen(restaurant: restaurant),
      ),
    );
  }
}

/// Layar Detail Riwayat Review Dinamis sesuai restoran yang dipilih:
/// Menampilkan foto restoran, info alamat/jam/telepon, 5 bintang `Penilaian`, dan `Ulasan` spesifik restoran tersebut.
class UserRiwayatDetailScreen extends StatelessWidget {
  final RestaurantModel restaurant;

  const UserRiwayatDetailScreen({
    super.key,
    required this.restaurant,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final liveRestaurant = state.restaurants.firstWhere(
      (r) => r.id == restaurant.id,
      orElse: () => restaurant,
    );
    final userReviews =
        liveRestaurant.reviews.where(state.isReviewByCurrentUser).toList();
    final latestUserReview = userReviews.isNotEmpty ? userReviews.first : null;
    final displayedRating =
        latestUserReview?.rating ?? liveRestaurant.averageRating;
    final displayedComment = latestUserReview != null &&
            latestUserReview.comment.isNotEmpty
        ? latestUserReview.comment
        : liveRestaurant.userHistoryComment;

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _UserSubpageHeader(
              eyebrow: 'RIWAYAT REVIEW',
              title: 'Detail Ulasan',
              icon: Icons.rate_review_outlined,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FoodViewUniversalImage(
                      imagePath: liveRestaurant.imageAsset,
                      width: double.infinity,
                      height: 195,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      liveRestaurant.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      liveRestaurant.category,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            liveRestaurant.address,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_filled_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          liveRestaurant.hours,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          liveRestaurant.phone,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Penilaian',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: FoodViewStarRow(
                        rating: displayedRating,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ulasan',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 120),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBEBEB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        displayedComment,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textDark,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Layar `Pengaturan` Modern untuk Role USER maupun PEMILIK RESTORAN.
class FoodViewSettingsScreen extends StatelessWidget {
  final bool isOwner;

  const FoodViewSettingsScreen({
    super.key,
    required this.isOwner,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final displayTitle = isOwner
        ? (state.ownerRestaurantName.isEmpty
            ? 'Restoran Anda'
            : state.ownerRestaurantName)
        : state.userDisplayName;
    final displayEmail = isOwner ? state.ownerEmail : state.userEmail;

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: Column(
          children: [
            // Clean Header Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isOwner ? 'MODE MITRA' : 'PENGATURAN AKUN',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: AppColors.warmBrown,
                          ),
                        ),
                        Text(
                          isOwner ? 'FoodView Mitra' : 'Pengaturan',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOwner
                          ? Icons.storefront_rounded
                          : Icons.person_outline_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                children: [
                  // Kartu Ringkasan Akun Aktif
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.card,
                    ),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: AppColors.softSage,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isOwner
                                    ? Icons.storefront_rounded
                                    : Icons.person_rounded,
                                size: 26,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.lightGreenPill,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isOwner ? 'Mitra' : 'Pengguna',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (displayEmail.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  displayEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.splashCream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.creamBorder),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 12,
                                color: AppColors.warmBrown,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Aktif',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warmBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'PREFERENSI APLIKASI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),

                  _SettingTile(
                    icon: Icons.lock_rounded,
                    label: 'Privasi Akun',
                    subtitle: 'Kelola keamanan & autentikasi akun Anda',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => isOwner
                              ? const OwnerAuthScreen()
                              : const UserAuthScreen(),
                        ),
                      );
                    },
                  ),
                  _SettingTile(
                    icon: Icons.language_rounded,
                    label: 'Bahasa',
                    subtitle: 'Bahasa pilihan antarmuka',
                    trailingPill: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softPeach,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Bahasa Indonesia',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warmBrown,
                        ),
                      ),
                    ),
                    onTap: () {
                      FoodViewDialogs.showStatusPopup(
                        context,
                        message: 'Bahasa Indonesia (Aktif)',
                      );
                    },
                  ),
                  _SettingTile(
                    icon: Icons.palette_outlined,
                    label: 'Tema Tampilan',
                    subtitle: 'Palet visual FoodView Hijau & Oranye',
                    onTap: () {
                      FoodViewDialogs.showStatusPopup(
                        context,
                        message: 'Tema FoodView Hijau & Oranye Aktif',
                      );
                    },
                  ),

                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'PERANGKAT & NAVIGASI AKUN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),

                  _SettingTile(
                    icon: Icons.notifications_active_outlined,
                    label: 'Tes Push Notification',
                    subtitle: 'Simulasi notifikasi ulasan & update',
                    showChevron: false,
                    trailingPill: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.send_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Kirim Uji',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    onTap: () {
                      final names = state.restaurants
                          .take(2)
                          .map((r) => r.name)
                          .join(' & ');
                      final title = isOwner
                          ? 'Komentar Baru untuk ${state.ownerRestaurantName.isEmpty ? 'Restoran Anda' : state.ownerRestaurantName}'
                          : 'FoodView Promo & Update';
                      final body = isOwner
                          ? 'Pelanggan Demo (5★): "Makanannya enak sekali!"'
                          : (names.isEmpty
                              ? 'Ada update menu terbaru hari ini.'
                              : '$names punya menu spesial hari ini!');

                      FirebaseHybridService.instance.triggerPushNotification(
                        title: title,
                        body: body,
                        targetScreen: isOwner ? 'owner_notifications' : null,
                        restaurantId:
                            isOwner ? state.activeOwnerRestaurantId : null,
                      );
                      LocalNotificationService.instance
                          .showOwnerReviewNotification(
                        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                        title: title,
                        body: body,
                        payload: isOwner ? 'owner_notifications' : null,
                      );
                    },
                  ),
                  _SettingTile(
                    icon: Icons.swap_horiz_rounded,
                    iconBg: AppColors.softPeach,
                    iconColor: AppColors.warmBrown,
                    label: isOwner
                        ? 'Masuk sebagai Pengguna'
                        : 'Masuk sebagai Pemilik Usaha',
                    subtitle: isOwner
                        ? 'Beralih ke antarmuka Penjelajah Kuliner'
                        : 'Beralih ke dashboard Mitra Restoran',
                    trailingPill: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softPeach,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Cepat',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warmBrown,
                        ),
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => isOwner
                              ? const UserAuthScreen()
                              : const OwnerAuthScreen(),
                        ),
                      );
                    },
                  ),
                  _SettingTile(
                    icon: Icons.logout_rounded,
                    iconBg: AppColors.softRed,
                    iconColor: AppColors.errorRed,
                    titleColor: AppColors.errorRed,
                    chevronColor: AppColors.errorRed,
                    label: isOwner ? 'Keluar Akun Mitra' : 'Keluar Akun',
                    subtitle: isOwner
                        ? 'Selesaikan sesi pengelolaan restoran'
                        : 'Keluar dari sesi akun Anda saat ini',
                    onTap: () async {
                      final confirmed =
                          await FoodViewDialogs.showLogoutConfirmDialog(
                        context,
                      );
                      if (confirmed && context.mounted) {
                        if (isOwner) {
                          await state.logoutOwner();
                        } else {
                          await state.logoutUser();
                        }
                        if (context.mounted) {
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                        }
                      }
                    },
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

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color titleColor;
  final Color chevronColor;
  final String label;
  final String subtitle;
  final Widget? trailingPill;
  final bool showChevron;
  final VoidCallback onTap;

  const _SettingTile({
    required this.icon,
    this.iconBg = AppColors.softSurface,
    this.iconColor = AppColors.primaryGreen,
    this.titleColor = AppColors.textDark,
    this.chevronColor = AppColors.textGray,
    required this.label,
    required this.subtitle,
    this.trailingPill,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailingPill != null) ...[
                  const SizedBox(width: 8),
                  trailingPill!,
                ],
                if (showChevron) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: chevronColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _UserSubpageHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final IconData icon;

  const _UserSubpageHeader({
    required this.eyebrow,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.warmBrown,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 18,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
