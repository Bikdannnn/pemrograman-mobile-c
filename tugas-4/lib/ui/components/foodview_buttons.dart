import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Tombol utama pill oranye sesuai design system FoodView modern.
class FoodViewPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool enabled;
  final double height;
  final double borderRadius;
  final IconData? trailingIcon;
  final IconData? leadingIcon;

  const FoodViewPrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.enabled = true,
    this.height = 46,
    this.borderRadius = 24,
    this.trailingIcon,
    this.leadingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (!enabled || states.contains(WidgetState.disabled)) {
              return AppColors.disabledButtonGray;
            }
            if (states.contains(WidgetState.pressed)) {
              return AppColors.darkOrange;
            }
            return AppColors.primaryOrange;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (!enabled || states.contains(WidgetState.disabled)) {
              return AppColors.textGray;
            }
            return AppColors.textDark;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 16),
              const SizedBox(width: 7),
            ],
            Text(
              text,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 7),
              Icon(trailingIcon, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tombol sekunder modern berbentuk pill lembut.
class FoodViewSecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final double height;

  const FoodViewSecondaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.softSurface,
          foregroundColor: AppColors.textDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.borderGray, width: 0.9),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Tombol bulat Favorit (Heart) bergaya floating circular card modern.
class FoodViewFavoriteButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;
  final double size;

  const FoodViewFavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isFavorite ? AppColors.primaryOrange : Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.subtle,
        ),
        child: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: size * 0.52,
          color: isFavorite ? Colors.white : AppColors.warmBrown,
        ),
      ),
    );
  }
}

/// Tombol bulat Chat Toko berwarna oranye (tetap dipertahankan untuk kompatibilitas).
class FoodViewChatCircleButton extends StatelessWidget {
  final VoidCallback onTap;
  final double size;

  const FoodViewChatCircleButton({
    super.key,
    required this.onTap,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primaryOrange,
          shape: BoxShape.circle,
          boxShadow: AppShadows.subtle,
        ),
        child: Icon(
          Icons.chat_bubble_outline_rounded,
          size: size * 0.52,
          color: Colors.white,
        ),
      ),
    );
  }
}
