import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Komponen Universal untuk menangani gambar network (CDN/API) maupun gambar aset lokal
class FoodViewUniversalImage extends StatelessWidget {
  final String imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final String? categoryHint;

  const FoodViewUniversalImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.categoryHint,
  });

  @override
  Widget build(BuildContext context) {
    final cleanPath = imagePath.trim();
    final isNetwork = cleanPath.startsWith('http://') || cleanPath.startsWith('https://');

    Widget imageWidget;

    if (cleanPath.isEmpty) {
      imageWidget = _buildPlaceholder();
    } else if (isNetwork) {
      imageWidget = Image.network(
        cleanPath,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.softSurface,
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryOrange,
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    } else {
      imageWidget = Image.asset(
        cleanPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  IconData _resolveCategoryIcon() {
    final hint = (categoryHint ?? '').toLowerCase();
    if (hint.contains('cafe') ||
        hint.contains('kopi') ||
        hint.contains('coffee') ||
        hint.contains('minuman')) {
      return Icons.local_cafe_rounded;
    }
    if (hint.contains('seafood') || hint.contains('ikan')) {
      return Icons.set_meal_rounded;
    }
    if (hint.contains('mie') ||
        hint.contains('ramen') ||
        hint.contains('bakso') ||
        hint.contains('sop') ||
        hint.contains('coto')) {
      return Icons.ramen_dining_rounded;
    }
    if (hint.contains('ayam') || hint.contains('cepat saji')) {
      return Icons.lunch_dining_rounded;
    }
    if (hint.contains('nasi') || hint.contains('warung')) {
      return Icons.rice_bowl_rounded;
    }
    if (hint.contains('bakery') ||
        hint.contains('kue') ||
        hint.contains('dessert')) {
      return Icons.bakery_dining_rounded;
    }
    return Icons.restaurant_rounded;
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.softSage,
      child: Center(
        child: Icon(
          _resolveCategoryIcon(),
          color: AppColors.primaryGreen.withAlpha(85),
          size: 32,
        ),
      ),
    );
  }
}
