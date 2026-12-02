import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/authorization_policy.dart';
import '../../../core/network/restaurant_place_result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_range_helper.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';

/// Formulir entri restoran untuk Pemilik Restoran.
/// Data dapat diisi manual atau diimpor dari Foursquare / OpenStreetMap.
class OwnerRestaurantFormScreen extends StatefulWidget {
  const OwnerRestaurantFormScreen({super.key});

  @override
  State<OwnerRestaurantFormScreen> createState() =>
      _OwnerRestaurantFormScreenState();
}

class _OwnerRestaurantFormScreenState extends State<OwnerRestaurantFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _addressController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _hoursController;
  late final TextEditingController _phoneController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _imageUrlController;
  final TextEditingController _searchController = TextEditingController();

  List<RestaurantPlaceResult> _results = const [];
  bool _isSearching = false;
  bool _isSaving = false;
  bool _hasSearched = false;
  String? _searchError;
  String _selectedPriceTag = PriceRangeHelper.midRange;

  @override
  void initState() {
    super.initState();
    final state = context.read<FoodViewUiState>();
    final existingIndex = state.restaurants.indexWhere(
      (r) => r.id == state.activeOwnerRestaurantId,
    );
    final existing =
        existingIndex >= 0 ? state.restaurants[existingIndex] : null;
    if (existing != null && existing.priceTag.isNotEmpty) {
      _selectedPriceTag = existing.priceTag;
    }
    _nameController = TextEditingController(
      text: existing?.name.isNotEmpty == true
          ? existing!.name
          : state.ownerRestaurantName,
    );
    _categoryController = TextEditingController(text: existing?.category ?? '');
    _addressController = TextEditingController(
      text: existing?.address.isNotEmpty == true
          ? existing!.address
          : state.ownerRestaurantAddress,
    );
    _latitudeController = TextEditingController(
      text: _formatCoordinate(existing?.latitude ?? state.userLatitude),
    );
    _longitudeController = TextEditingController(
      text: _formatCoordinate(existing?.longitude ?? state.userLongitude),
    );
    _hoursController = TextEditingController(text: existing?.hours ?? '');
    _phoneController = TextEditingController(
      text: existing?.phone.isNotEmpty == true
          ? existing!.phone
          : state.ownerPhone,
    );
    _descriptionController = TextEditingController(
      text: existing?.description.isNotEmpty == true
          ? existing!.description
          : state.ownerRestaurantBio,
    );
    _imageUrlController = TextEditingController(text: existing?.imageAsset ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _hoursController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _formatCoordinate(double? value) {
    if (value == null) return '';
    return value.toStringAsFixed(6);
  }

  bool get _isFilled =>
      _nameController.text.trim().isNotEmpty &&
      _addressController.text.trim().isNotEmpty &&
      double.tryParse(_latitudeController.text.trim()) != null &&
      double.tryParse(_longitudeController.text.trim()) != null;

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _searchError = null;
    });

    final state = context.read<FoodViewUiState>();
    final results = await state.searchRestaurantPlaces(query);
    if (!mounted) return;

    setState(() {
      _results = results;
      _isSearching = false;
      if (results.isEmpty) {
        _searchError = 'Restoran tidak ditemukan. Isi data secara manual.';
      }
    });
  }

  void _applyPlace(RestaurantPlaceResult place) {
    setState(() {
      _nameController.text = place.name;
      if (place.category.isNotEmpty) {
        _categoryController.text = place.category;
      }
      _addressController.text = place.address;
      _latitudeController.text = place.latitude.toStringAsFixed(6);
      _longitudeController.text = place.longitude.toStringAsFixed(6);
      if (place.hours.isNotEmpty) {
        _hoursController.text = place.hours;
      }
      if (place.phone.isNotEmpty) {
        _phoneController.text = place.phone;
      }
      if (place.imageUrl.isNotEmpty) {
        _imageUrlController.text = place.imageUrl;
      }
      _results = const [];
    });
  }

  Future<void> _save() async {
    if (!_isFilled || _isSaving) return;

    setState(() => _isSaving = true);
    final state = context.read<FoodViewUiState>();
    final result = await state.saveOwnerRestaurant(
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      address: _addressController.text.trim(),
      latitude: double.parse(_latitudeController.text.trim()),
      longitude: double.parse(_longitudeController.text.trim()),
      hours: _hoursController.text.trim(),
      phone: _phoneController.text.trim(),
      description: _descriptionController.text.trim(),
      imageUrl: _imageUrlController.text.trim(),
      priceTag: _selectedPriceTag,
    );
    if (!mounted) return;

    setState(() => _isSaving = false);

    if (!result.saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.lastAuthorizationError ??
                'Gagal menyimpan entri restoran.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.synced
              ? 'Restoran tersimpan di Firestore.'
              : 'Restoran tersimpan di perangkat. Firestore belum aktif '
                  'atau menolak akses.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    if (!state.hasPermission(AppPermission.accessOwnerDashboard)) {
      return Scaffold(
        backgroundColor: AppColors.canvasBg,
        body: SafeArea(
          child: Column(
            children: [
              _buildMitraHeader(context, title: 'FoodView Mitra'),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      AuthorizationPolicy.deniedMessage(
                        AppPermission.accessOwnerDashboard,
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildMitraHeader(context, title: 'FoodView Mitra'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                children: [
                  // Section Impor dari API
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      'Impor dari API',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _search(),
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration(
                            'Cari restoran (mis. Warung Nasi Gowa)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: _isSearching ? null : _search,
                            icon: _isSearching
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.search_rounded, size: 18),
                            label: const Text(
                              'Cari dari API',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppColors.primaryGreen.withAlpha(140),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ),
                        if (_searchError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _searchError!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        if (_results.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: Color(0xFFECEEE9)),
                          for (final place in _results)
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 2,
                              ),
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.softSage,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  size: 18,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              title: Text(
                                place.name,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              subtitle: Text(
                                '${place.address}\n${place.source} • '
                                '${place.latitude.toStringAsFixed(4)}, '
                                '${place.longitude.toStringAsFixed(4)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textGray,
                                ),
                              ),
                              isThreeLine: true,
                              onTap: () => _applyPlace(place),
                            ),
                        ] else if (_hasSearched &&
                            !_isSearching &&
                            _searchError == null)
                          const SizedBox.shrink(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Section Data Restoran
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      'Data Restoran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _nameController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('Nama restoran'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _categoryController,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration:
                              _inputDecoration('Kategori (mis. Ayam, Nasi)'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _addressController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('Alamat lengkap'),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _latitudeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                                decoration: _inputDecoration('Latitude'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _longitudeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                                decoration: _inputDecoration('Longitude'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _hoursController,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('Jam operasional'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('Nomor telepon'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _descriptionController,
                          maxLines: 3,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('Deskripsi restoran'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _imageUrlController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: _inputDecoration('URL foto (opsional)'),
                        ),
                        if (_imageUrlController.text.trim().startsWith('http://') ||
                            _imageUrlController.text
                                .trim()
                                .startsWith('https://')) ...[
                          const SizedBox(height: 10),
                          FoodViewUniversalImage(
                            imagePath: _imageUrlController.text.trim(),
                            width: double.infinity,
                            height: 145,
                            borderRadius: BorderRadius.circular(14),
                            categoryHint: _categoryController.text,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Section Kisaran Harga
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      'Kisaran Harga',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PriceRangeHelper.allRanges
                        .map(
                          (range) => FoodViewFilterChip(
                            label: range,
                            selected: _selectedPriceTag == range,
                            onTap: () =>
                                setState(() => _selectedPriceTag = range),
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 22),

                  // Tombol Simpan Restoran (Hijau Tua)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isFilled && !_isSaving ? _save : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.disabledButtonGray,
                        disabledForegroundColor: AppColors.textGray,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        _isSaving ? 'Menyimpan...' : 'Simpan Restoran',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      state.isFirebaseConnected
                          ? 'Entri disimpan ke Firestore.'
                          : 'Firebase belum terhubung. Entri disimpan di perangkat '
                              'dan disinkronkan saat Firebase aktif.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMitraHeader(BuildContext context, {required String title}) {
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
              Icons.person_outline_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
      filled: true,
      fillColor: AppColors.softSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.primaryGreen,
          width: 1.2,
        ),
      ),
    );
  }
}
