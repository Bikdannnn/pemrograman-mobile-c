/// Role pengguna dalam sistem Role-Based Access Control (RBAC) FoodView.
enum UserRole {
  guest,
  user,
  owner;

  String get displayLabel => switch (this) {
        UserRole.guest => 'Tamu (Belum Masuk)',
        UserRole.user => 'Pengguna',
        UserRole.owner => 'Pemilik Restoran',
      };

  static UserRole fromRoleString(String? raw) {
    return switch (raw) {
      'user' => UserRole.user,
      'owner' => UserRole.owner,
      _ => UserRole.guest,
    };
  }
}

/// Daftar izin (permissions) untuk Authorization berbasis Role (RBAC).
enum AppPermission {
  viewCatalog,
  toggleFavorite,
  writeReview,
  viewReviewHistory,
  accessOwnerDashboard,
  manageMenus,
  viewOwnerNotifications,
}

/// Kebijakan Otorisasi berbasis Role (RBAC - Role-Based Access Control) FoodView.
/// Menentukan hak akses setiap role (`guest`, `user`, `owner`) serta kepemilikan resource.
class AuthorizationPolicy {
  static const Map<UserRole, Set<AppPermission>> _rolePermissions = {
    UserRole.guest: {
      AppPermission.viewCatalog,
    },
    UserRole.user: {
      AppPermission.viewCatalog,
      AppPermission.toggleFavorite,
      AppPermission.writeReview,
      AppPermission.viewReviewHistory,
    },
    UserRole.owner: {
      AppPermission.viewCatalog,
      AppPermission.accessOwnerDashboard,
      AppPermission.manageMenus,
      AppPermission.viewOwnerNotifications,
    },
  };

  /// Memeriksa apakah [role] memiliki izin [permission].
  static bool hasPermission(UserRole role, AppPermission permission) {
    return _rolePermissions[role]?.contains(permission) ?? false;
  }

  /// Memeriksa apakah pemilik dengan [role] dan [ownerRestaurantId] berhak mengelola
  /// menu pada restoran [targetRestaurantId].
  static bool canManageRestaurantMenu({
    required UserRole role,
    required String? ownerRestaurantId,
    required String targetRestaurantId,
  }) {
    if (!hasPermission(role, AppPermission.manageMenus)) return false;
    if (ownerRestaurantId == null || ownerRestaurantId.isEmpty) return false;
    return ownerRestaurantId == targetRestaurantId;
  }

  /// Pesan penolakan akses yang jelas dalam Bahasa Indonesia.
  static String deniedMessage(AppPermission permission) {
    return switch (permission) {
      AppPermission.viewCatalog => 'Akses katalog tidak diizinkan.',
      AppPermission.toggleFavorite =>
        'Silakan masuk sebagai Pengguna untuk menyimpan favorit.',
      AppPermission.writeReview =>
        'Silakan masuk sebagai Pengguna untuk memberikan rating dan ulasan.',
      AppPermission.viewReviewHistory =>
        'Riwayat ulasan hanya dapat diakses oleh Pengguna yang sudah masuk.',
      AppPermission.accessOwnerDashboard =>
        'Akses ditolak. Halaman ini khusus untuk Pemilik Restoran yang sudah masuk.',
      AppPermission.manageMenus =>
        'Akses ditolak. Hanya Pemilik Restoran sah yang dapat mengelola menu miliknya.',
      AppPermission.viewOwnerNotifications =>
        'Notifikasi restoran hanya dapat dilihat oleh Pemilik Restoran yang sudah masuk.',
    };
  }
}
