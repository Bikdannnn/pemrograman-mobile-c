import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/authorization_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import 'owner_auth_screen.dart';
import 'owner_notification_screen.dart';
import 'owner_profile_screen.dart';

/// Main Shell untuk Role PEMILIK RESTORAN (`Notifikasi`, `Profil Restoran`)
/// — tanpa fitur Chat.
class OwnerMainScreen extends StatefulWidget {
  const OwnerMainScreen({super.key});

  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  int _currentIndex = 1; // Default membuka Profil Restoran

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.hasPermission(AppPermission.accessOwnerDashboard)) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: AppColors.primaryOrange,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Akses Ditolak',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AuthorizationPolicy.deniedMessage(
                      AppPermission.accessOwnerDashboard,
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 210,
                    height: 38,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const OwnerAuthScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Masuk Pemilik Restoran'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => state.setRole(AppActiveRole.user),
                    child: const Text('Kembali ke Beranda Pengguna'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: const [
            OwnerNotificationScreen(),
            OwnerProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: FoodViewOwnerBottomNav(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
      ),
    );
  }
}
