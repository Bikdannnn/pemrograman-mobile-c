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
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primaryGreen,
          title: const Text(
            'Entri Restoran',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              AuthorizationPolicy.deniedMessage(
                AppPermission.accessOwnerDashboard,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textGray),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        title: const Text(
          'Entri Restoran',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          const Text(
            'Impor dari API',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration(
              'Cari restoran (mis. Warung Nasi Gowa)',
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSearching ? null : _search,
              icon: _isSearching
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search_rounded, size: 18),
              label: const Text('Cari dari API'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          if (_searchError != null) ...[
            const SizedBox(height: 8),
            Text(
              _searchError!,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textGray,
              ),
            ),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final place in _results)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primaryGreen,
                ),
                title: Text(
                  place.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                subtitle: Text(
                  '${place.address}\n${place.source} • '
                  '${place.latitude.toStringAsFixed(4)}, '
                  '${place.longitude.toStringAsFixed(4)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textGray,
                  ),
                ),
                isThreeLine: true,
                onTap: () => _applyPlace(place),
              ),
          ] else if (_hasSearched && !_isSearching && _searchError == null)
            const SizedBox.shrink(),

          const SizedBox(height: 16),
          const Text(
            'Data Restoran',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration('Nama restoran'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _categoryController,
            decoration: _inputDecoration('Kategori (mis. Ayam, Nasi)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _addressController,
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration('Alamat lengkap'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDecoration('Latitude'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDecoration('Longitude'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _hoursController,
            decoration: _inputDecoration('Jam operasional'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: _inputDecoration('Nomor telepon'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: _inputDecoration('Deskripsi restoran'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _imageUrlController,
            decoration: _inputDecoration('URL foto (opsional)'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Kisaran Harga',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PriceRangeHelper.allRanges
                .map(
                  (range) => FoodViewFilterChip(
                    label: range,
                    selected: _selectedPriceTag == range,
                    onTap: () => setState(() => _selectedPriceTag = range),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          FoodViewPrimaryButton(
            text: _isSaving ? 'Menyimpan...' : 'Simpan Restoran',
            onPressed: _isFilled && !_isSaving ? _save : null,
            enabled: _isFilled && !_isSaving,
          ),
          const SizedBox(height: 12),
          Text(
            state.isFirebaseConnected
                ? 'Entri disimpan ke Firestore.'
                : 'Firebase belum terhubung. Entri disimpan di perangkat '
                    'dan disinkronkan saat Firebase aktif.',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 11, color: AppColors.textGray),
      filled: true,
      fillColor: const Color(0xFFF7F7F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryOrange),
      ),
    );
  }
}
