import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/authorization_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/open_culinary_api_service.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import '../user/user_auth_screen.dart';
import '../user/user_profile_screen.dart';
import 'owner_auth_screen.dart';
import 'owner_restaurant_form_screen.dart';

/// Layar `Profil Restoran` pada Role PEMILIK RESTORAN sesuai `PEMILIK RESTORAN.svg`.
class OwnerProfileScreen extends StatelessWidget {
  const OwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.isOwnerLoggedIn) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.storefront_rounded,
              size: 70,
              color: Color(0xFFD9D9D9),
            ),
            const SizedBox(height: 10),
            const Text(
              'Masuk ke Akun Pemilik Restoran',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 180,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OwnerAuthScreen(),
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
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 96),
      child: Column(
        children: [
          // Avatar Restoran + Badge Kamera Oranye
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.softSage,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: AppShadows.card,
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 42,
                  color: AppColors.primaryGreen,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OwnerRestaurantFormScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.warmBrown,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  state.ownerRestaurantName.isEmpty
                      ? 'Belum ada entri restoran'
                      : state.ownerRestaurantName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OwnerRestaurantFormScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Pill Role + Email + Firebase Auth
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.softSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderGray.withAlpha(110)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 13,
                  color: AppColors.primaryGreen,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${state.currentUserRole.displayLabel}'
                    '${state.ownerEmail.isNotEmpty ? ' • ${state.ownerEmail}' : ''}'
                    ' • ${state.isFirebaseConnected ? 'Firebase Auth' : 'Local Auth'}',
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

          const SizedBox(height: 16),

          // Kartu Status Warung
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.softSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.access_time_rounded,
                    size: 20,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Status Warung',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        state.ownerRestaurantAddress.isNotEmpty
                            ? state.ownerRestaurantAddress
                            : (state.ownerRestaurantBio.isNotEmpty
                                ? state.ownerRestaurantBio
                                : 'Lengkapi data restoran Anda'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Aktif',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'AKSI KELOLA MITRA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  '4 Layanan',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          _OwnerActionRow(
            icon: Icons.add_business_rounded,
            label: 'Entri / Impor Restoran',
            subtitle: 'Sinkronisasi data warung & lokasi peta',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OwnerRestaurantFormScreen(),
                ),
              );
            },
          ),
          _OwnerActionRow(
            icon: Icons.restaurant_menu_rounded,
            iconColor: AppColors.warmBrown,
            label: 'Manajemen Menu',
            subtitle: 'Kelola katalog hidangan, harga & deskripsi',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OwnerMenuManagementScreen(),
                ),
              );
            },
          ),
          _OwnerActionRow(
            icon: Icons.rate_review_outlined,
            label: 'Lihat Rating & Review',
            subtitle: 'Pantau ulasan & penilaian pelanggan',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OwnerRatingReviewListScreen(),
                ),
              );
            },
          ),
          _OwnerActionRow(
            icon: Icons.settings_outlined,
            label: 'Pengaturan',
            subtitle: 'Privasi akun, notifikasi & preferensi',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FoodViewSettingsScreen(isOwner: true),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OwnerActionRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _OwnerActionRow({
    required this.icon,
    this.iconColor = AppColors.primaryGreen,
    required this.label,
    required this.subtitle,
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
                    color: AppColors.softSurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 21, color: iconColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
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

/// Layar `Manajemen Menu` sesuai `PEMILIK RESTORAN.svg`.
class OwnerMenuManagementScreen extends StatelessWidget {
  const OwnerMenuManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.hasPermission(AppPermission.manageMenus)) {
      return Scaffold(
        backgroundColor: AppColors.canvasBg,
        appBar: const _MitraHeaderBar(title: 'Manajemen Menu'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              AuthorizationPolicy.deniedMessage(AppPermission.manageMenus),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
            ),
          ),
        ),
      );
    }

    final ownerMenus = state.menus
        .where((m) => m.restaurantId == state.activeOwnerRestaurantId)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      appBar: const _MitraHeaderBar(title: 'Manajemen Menu'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          // Tombol "+ Tambah menu baru"
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OwnerMenuFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text(
                'Tambah menu baru',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          if (ownerMenus.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada menu. Tambahkan menu pertama Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textGray),
                ),
              ),
            )
          else
            for (final menu in ownerMenus)
              FoodViewOwnerMenuCard(
                name: menu.name,
                description: menu.description,
                price: menu.price,
                imageAsset: menu.networkImageUrl ?? menu.imageAsset,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OwnerMenuReviewDetailScreen(menu: menu),
                  ),
                );
              },
              onEdit: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OwnerMenuFormScreen(existingMenu: menu),
                  ),
                );
              },
              onDelete: () {
                state.deleteOwnerMenu(menu.id);
              },
            ),
        ],
      ),
    );
  }
}

/// Layar `Tambah Menu` & `Edit Menu` sesuai `PEMILIK RESTORAN.svg`,
/// dilengkapi fitur pilih cepat dari **Katalog Resep Open-Source API** (`DummyJSON` / `TheMealDB`).
class OwnerMenuFormScreen extends StatefulWidget {
  final MenuModel? existingMenu;

  const OwnerMenuFormScreen({
    super.key,
    this.existingMenu,
  });

  @override
  State<OwnerMenuFormScreen> createState() => _OwnerMenuFormScreenState();
}

class _OwnerMenuFormScreenState extends State<OwnerMenuFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  String? _photoFileName;
  String? _networkImageUrl;

  bool get _isEditMode => widget.existingMenu != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existingMenu;
    _nameController = TextEditingController(text: m?.name ?? '');
    _priceController = TextEditingController(
      text: m?.price.replaceAll('Rp', '').replaceAll('Rp.', '') ?? '',
    );
    _descController = TextEditingController(text: m?.description ?? '');
    _photoFileName = m?.fileName;
    _networkImageUrl = m?.networkImageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  bool get _isFilled =>
      _nameController.text.trim().isNotEmpty &&
      _priceController.text.trim().isNotEmpty &&
      _descController.text.trim().isNotEmpty &&
      _photoFileName != null;

  void _applyOpenApiDish(OpenApiDishModel dish) {
    setState(() {
      _nameController.text = dish.name;
      _priceController.text = dish.estimatedPrice.replaceAll('Rp', '');
      _descController.text = dish.instructions.isNotEmpty
          ? dish.instructions
          : 'Hidangan khas ${dish.areaOrCuisine} (${dish.caloriesPerServing} kkal).';
      _photoFileName = '${dish.id}.jpg';
      _networkImageUrl = dish.imageUrl.isNotEmpty ? dish.imageUrl : null;
    });
  }

  Future<void> _submit() async {
    if (!_isFilled) return;

    final state = context.read<FoodViewUiState>();
    if (_isEditMode) {
      state.updateOwnerMenu(
        id: widget.existingMenu!.id,
        name: _nameController.text.trim(),
        price: _priceController.text.trim(),
        description: _descController.text.trim(),
        fileName: _photoFileName,
      );
      await FoodViewDialogs.showStatusPopup(
        context,
        message: 'Berhasil Terkirim!',
      );
    } else {
      state.addOwnerMenu(
        name: _nameController.text.trim(),
        price: _priceController.text.trim(),
        description: _descController.text.trim(),
        networkImageUrl: _networkImageUrl,
        fileName: _photoFileName!,
      );
      await FoodViewDialogs.showStatusPopup(
        context,
        message: 'Berhasil Ditambah!',
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final hasAccess = _isEditMode
        ? state.canManageMenu(widget.existingMenu!.restaurantId)
        : state.hasPermission(AppPermission.manageMenus);

    if (!hasAccess) {
      return Scaffold(
        backgroundColor: AppColors.canvasBg,
        appBar: _MitraHeaderBar(
          title: _isEditMode ? 'Edit Menu' : 'Tambah Menu',
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              AuthorizationPolicy.deniedMessage(AppPermission.manageMenus),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
            ),
          ),
        ),
      );
    }

    final apiDishes = state.openDishesState.dataOrNull ?? const [];

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      appBar: _MitraHeaderBar(
        title: _isEditMode ? 'Edit Menu' : 'Tambah Menu',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FoodViewAuthInputField(
              controller: _nameController,
              hintText: 'Nama menu',
              icon: Icons.person_rounded,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            FoodViewAuthInputField(
              controller: _priceController,
              hintText: 'Harga menu',
              icon: Icons.email_rounded,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // Kotak Deskripsi Menu (persis PEMILIK RESTORAN.svg)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderGray, width: 0.9),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.phone_rounded,
                        size: 17,
                        color: AppColors.primaryGreen,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Deskripsi menu',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 92,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBEBEB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: TextField(
                      controller: _descController,
                      maxLines: 4,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textDark,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Ketikkan sesuatu...',
                        hintStyle: TextStyle(
                          fontSize: 11,
                          color: AppColors.textGray,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Kotak Foto Menu (persis PEMILIK RESTORAN.svg)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderGray, width: 0.9),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.insert_drive_file_rounded,
                        size: 17,
                        color: AppColors.primaryGreen,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Foto menu',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBEBEB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: _photoFileName == null
                          ? InkWell(
                              onTap: () {
                                final slug = _nameController.text
                                    .trim()
                                    .toLowerCase()
                                    .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
                                setState(() {
                                  _photoFileName =
                                      '${slug.isEmpty ? 'menu' : slug}-'
                                      '${DateTime.now().millisecondsSinceEpoch}.jpg';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB5B5B5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '+ Tambah file',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _photoFileName!,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                InkWell(
                                  onTap: () {
                                    setState(() => _photoFileName = null);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFB5B5B5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '↻ Ubah',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: Colors.white,
                                      ),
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

            const SizedBox(height: 18),

            FoodViewPrimaryButton(
              text: _isEditMode ? 'Edit' : 'Tambah',
              enabled: _isFilled,
              onPressed: _submit,
            ),

            if (apiDishes.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text(
                'Import Cepat dari Katalog Open-Source API:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: apiDishes.take(6).map((dish) {
                  return ActionChip(
                    backgroundColor: AppColors.lightGreenPill,
                    side: BorderSide.none,
                    label: Text(
                      '+ ${dish.name}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _applyOpenApiDish(dish),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Layar Daftar `Rating & Review` pada Role PEMILIK RESTORAN sesuai `PEMILIK RESTORAN.svg`.
class OwnerRatingReviewListScreen extends StatelessWidget {
  const OwnerRatingReviewListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.hasPermission(AppPermission.manageMenus)) {
      return Scaffold(
        backgroundColor: AppColors.canvasBg,
        appBar: const _MitraHeaderBar(title: 'Rating & Review'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              AuthorizationPolicy.deniedMessage(AppPermission.manageMenus),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
            ),
          ),
        ),
      );
    }

    RestaurantModel? ownerRestaurant;
    for (final r in state.restaurants) {
      if (r.id == state.activeOwnerRestaurantId) {
        ownerRestaurant = r;
        break;
      }
    }
    final restaurantReviews = ownerRestaurant?.reviews ?? const <ReviewModel>[];
    final ownerMenus = state.menus
        .where((m) => m.restaurantId == state.activeOwnerRestaurantId)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      appBar: const _MitraHeaderBar(title: 'Rating & Review'),
      body: ownerMenus.isEmpty && restaurantReviews.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada ulasan restoran maupun menu untuk ditinjau.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textGray),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                if (restaurantReviews.isNotEmpty) ...[
                  Text(
                    'Ulasan Restoran (${restaurantReviews.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final rev in restaurantReviews)
                    FoodViewReviewCommentTile(
                      userName: rev.userName,
                      comment: rev.comment,
                      avatarAsset: rev.avatarAsset,
                      rating: rev.rating,
                    ),
                  const SizedBox(height: 14),
                ],
                if (ownerMenus.isNotEmpty) ...[
                  const Text(
                    'Ulasan per Menu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final menu in ownerMenus)
                    FoodViewOwnerMenuCard(
                      name: menu.name,
                      description: menu.description,
                      price: menu.price,
                      imageAsset: menu.networkImageUrl ?? menu.imageAsset,
                      isReviewMode: true,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                OwnerMenuReviewDetailScreen(menu: menu),
                          ),
                        );
                      },
                    ),
                ],
              ],
            ),
    );
  }
}

/// Layar Detail `Rating & Review` per Menu pada Role PEMILIK RESTORAN sesuai `PEMILIK RESTORAN.svg`.
class OwnerMenuReviewDetailScreen extends StatelessWidget {
  final MenuModel menu;

  const OwnerMenuReviewDetailScreen({
    super.key,
    required this.menu,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();
    final liveMenu = state.menus.firstWhere(
      (m) => m.id == menu.id,
      orElse: () => menu,
    );

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      appBar: const _MitraHeaderBar(title: 'Rating & Review'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FoodViewUniversalImage(
              imagePath: liveMenu.networkImageUrl ?? liveMenu.imageAsset,
              width: double.infinity,
              height: 195,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 12),
            Text(
              liveMenu.price,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              liveMenu.name,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              liveMenu.description,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textGray,
                height: 1.38,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '${liveMenu.reviews.length} Komentar',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            if (liveMenu.reviews.isEmpty)
              const Text(
                'Belum ada ulasan untuk menu ini.',
                style: TextStyle(fontSize: 11, color: AppColors.textGray),
              ),
            for (final rev in liveMenu.reviews)
              FoodViewReviewCommentTile(
                userName: rev.userName,
                comment: rev.comment,
                avatarAsset: rev.avatarAsset,
                rating: rev.rating,
              ),
          ],
        ),
      ),
    );
  }
}


class _MitraHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const _MitraHeaderBar({required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvasBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'MODE MITRA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.warmBrown,
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
