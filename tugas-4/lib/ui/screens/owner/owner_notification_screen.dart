import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/authorization_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import 'owner_profile_screen.dart';

/// Layar `Notifikasi` pada Role PEMILIK RESTORAN sesuai `PEMILIK RESTORAN.svg`:
/// Menampilkan daftar notifikasi rating bintang dari pelanggan (`Gibran Nur Saleh memberi 5 bintang.`, dsb.).
class OwnerNotificationScreen extends StatelessWidget {
  const OwnerNotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.hasPermission(AppPermission.viewOwnerNotifications)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AuthorizationPolicy.deniedMessage(
              AppPermission.viewOwnerNotifications,
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Text(
            'Notifikasi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
        Expanded(
          child: state.ownerNotifications.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Belum ada notifikasi ulasan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: state.ownerNotifications.length,
                  itemBuilder: (context, index) {
                    final notif = state.ownerNotifications[index];
                    return FoodViewNotificationTile(
                      menuName: notif.menuName,
                      userName: notif.userName,
                      stars: notif.stars,
                      avatarAsset: notif.avatarAsset,
                      onTap: () {
                        final ownerMenus = state.menus
                            .where(
                              (m) =>
                                  m.restaurantId ==
                                  state.activeOwnerRestaurantId,
                            )
                            .toList();
                        if (ownerMenus.isEmpty) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OwnerMenuReviewDetailScreen(
                              menu: ownerMenus.first,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
