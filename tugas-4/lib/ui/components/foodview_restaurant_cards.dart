import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'foodview_buttons.dart';
import 'foodview_network_image.dart';
import 'foodview_star_rating.dart';

/// Kartu Restoran Vertikal Modern sesuai desain Beranda baru:
/// Foto besar di atas dengan badge jarak (putih), badge jam buka (hijau tua),
/// tombol Favorit bulat di kanan atas, lalu kategori + pill rating peach,
/// nama restoran bold, alamat, dan footer estimasi harga (jika tersedia).
class FoodViewModernRestaurantCard extends StatelessWidget {
  final String name;
  final String category;
  final String address;
  final String imageAsset;
  final String distanceText;
  final String hoursText;
  final String priceText;
  final double rating;
  final int reviewCount;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  const FoodViewModernRestaurantCard({
    super.key,
    required this.name,
    required this.category,
    required this.address,
    required this.imageAsset,
    this.distanceText = '',
    this.hoursText = '',
    this.priceText = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Area Foto + Overlay Badges
            Stack(
              children: [
                FoodViewUniversalImage(
                  imagePath: imageAsset,
                  width: double.infinity,
                  height: 156,
                  borderRadius: BorderRadius.circular(14),
                  categoryHint: '$name $category',
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  right: 54,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (distanceText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: AppShadows.subtle,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.near_me_rounded,
                                size: 11,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                distanceText,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (hoursText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            hoursText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (onFavoriteTap != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: FoodViewFavoriteButton(
                      isFavorite: isFavorite,
                      onTap: onFavoriteTap!,
                      size: 34,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Kategori & Rating Pill
            Row(
              children: [
                Expanded(
                  child: Text(
                    category.isNotEmpty ? category : 'Restoran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (rating > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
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
                          size: 13,
                          color: AppColors.starYellow,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (reviewCount > 0) ...[
                          const SizedBox(width: 3),
                          Text(
                            '($reviewCount)',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),

            // Nama Restoran
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 5),

            // Alamat
            if (address.isNotEmpty)
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 13.5,
                    color: AppColors.textGray,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      address,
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

            // Footer Harga (tampil hanya jika data harga ada)
            if (priceText.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estimasi Harga',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      priceText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kartu Restoran Horizontal Modern (digunakan pada Pencarian & hasil list ringkas).
class FoodViewRestaurantCard extends StatelessWidget {
  final String name;
  final String category;
  final String address;
  final String imageAsset;
  final double rating;
  final String reviewerCount;
  final bool starsOnTop;
  final VoidCallback? onTap;

  const FoodViewRestaurantCard({
    super.key,
    required this.name,
    required this.category,
    required this.address,
    required this.imageAsset,
    this.rating = 0,
    this.reviewerCount = '',
    this.starsOnTop = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(14),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            FoodViewUniversalImage(
              imagePath: imageAsset,
              width: 68,
              height: 68,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (starsOnTop) ...[
                    FoodViewStarRow(rating: rating, size: 12),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textGray,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  const Divider(height: 1, color: Color(0xFFEEEEEE)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 12,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (!starsOnTop) ...[
                    const SizedBox(height: 3),
                    FoodViewStarRow(
                      rating: rating,
                      size: 12,
                      reviewerCountText: reviewerCount,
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
}

/// Kartu "Top of the Week" berlatar krem `#FEFBE9` pada Beranda User (`Black Canyon - Pastrami Pizza`).
class FoodViewTopOfTheWeekCard extends StatelessWidget {
  final String restaurantName;
  final String dishName;
  final String price;
  final String dishImageAsset;
  final String sideImageAsset;
  final VoidCallback? onTap;

  const FoodViewTopOfTheWeekCard({
    super.key,
    required this.restaurantName,
    required this.dishName,
    required this.price,
    required this.dishImageAsset,
    required this.sideImageAsset,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.splashCream,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  size: 14,
                  color: AppColors.starYellow,
                ),
                SizedBox(width: 4),
                Text(
                  'Top of the Week',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              restaurantName,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(12),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        FoodViewUniversalImage(
                          imagePath: dishImageAsset,
                          width: 60,
                          height: 60,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FoodViewStarRow(rating: 5.0, size: 11),
                              const SizedBox(height: 2),
                              Text(
                                restaurantName,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                dishName,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textGray,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                price,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryOrange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FoodViewUniversalImage(
                  imagePath: sideImageAsset,
                  width: 68,
                  height: 68,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu Restoran dengan tombol "Lihat" penuh di bawah (digunakan pada `Components.svg` & `Riwayat Review`).
class FoodViewRiwayatRestaurantCard extends StatelessWidget {
  final String name;
  final String category;
  final String address;
  final String imageAsset;
  final double rating;
  final VoidCallback onViewTap;

  const FoodViewRiwayatRestaurantCard({
    super.key,
    required this.name,
    required this.category,
    required this.address,
    required this.imageAsset,
    this.rating = 0,
    required this.onViewTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(18),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              FoodViewUniversalImage(
                imagePath: imageAsset,
                width: 68,
                height: 68,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      category,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 1, color: Color(0xFFEEEEEE)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 12,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            address,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    FoodViewStarRow(rating: rating, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: ElevatedButton(
              onPressed: onViewTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Lihat',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu Restoran Favorit pada tab `Favoritku -> Restoran` sesuai `Components.svg` & `USER.svg`:
/// Memiliki badge `⭐ 5,0` di pojok kiri bawah foto dan ikon hati oranye di kanan atas.
class FoodViewFavoriteRestaurantCard extends StatelessWidget {
  final String name;
  final String category;
  final String address;
  final String imageAsset;
  final String ratingText;
  final VoidCallback? onTap;
  final VoidCallback? onRemoveFavorite;

  const FoodViewFavoriteRestaurantCard({
    super.key,
    required this.name,
    required this.category,
    required this.address,
    required this.imageAsset,
    this.ratingText = '',
    this.onTap,
    this.onRemoveFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                FoodViewUniversalImage(
                  imagePath: imageAsset,
                  width: 70,
                  height: 70,
                  borderRadius: BorderRadius.circular(8),
                ),
                if (ratingText.isNotEmpty)
                  Positioned(
                    left: 6,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 11,
                            color: AppColors.starYellow,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            ratingText,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onRemoveFavorite,
                        child: const Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Color(0xFFEEEEEE)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 12,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

/// Kartu skeleton loading yang meniru tata letak `FoodViewModernRestaurantCard`.
class FoodViewRestaurantSkeletonCard extends StatefulWidget {
  const FoodViewRestaurantSkeletonCard({super.key});

  @override
  State<FoodViewRestaurantSkeletonCard> createState() =>
      _FoodViewRestaurantSkeletonCardState();
}

class _FoodViewRestaurantSkeletonCardState
    extends State<FoodViewRestaurantSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bone(double? width, double height, {double radius = 8}) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          const Color(0xFFEDEDED),
          const Color(0xFFDCDCDC),
          _controller.value,
        )!;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bone(double.infinity, 156, radius: 14),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _bone(null, 16, radius: 6)),
              const SizedBox(width: 24),
              _bone(54, 20, radius: 10),
            ],
          ),
          const SizedBox(height: 8),
          _bone(140, 12, radius: 6),
          const SizedBox(height: 10),
          Row(
            children: [
              _bone(90, 12, radius: 6),
              const SizedBox(width: 12),
              _bone(70, 12, radius: 6),
            ],
          ),
        ],
      ),
    );
  }
}
