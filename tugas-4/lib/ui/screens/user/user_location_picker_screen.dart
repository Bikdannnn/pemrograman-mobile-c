import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/open_culinary_api_service.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';

/// Layar untuk mengatur lokasi secara manual lewat OpenStreetMap Nominatim.
/// Berguna saat GPS tidak tersedia atau lokasi perkiraan IP tidak akurat.
class UserLocationPickerScreen extends StatefulWidget {
  const UserLocationPickerScreen({super.key});

  @override
  State<UserLocationPickerScreen> createState() =>
      _UserLocationPickerScreenState();
}

class _UserLocationPickerScreenState extends State<UserLocationPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<OsmPlaceResult> _results = const [];
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _error;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _hasSearched = true;
    });

    final state = context.read<FoodViewUiState>();
    final results = await state.searchAddressOnOsm(query);
    if (!mounted) return;

    setState(() {
      _results = results;
      _isLoading = false;
      if (results.isEmpty) {
        _error = 'Alamat tidak ditemukan. Coba kata kunci lain.';
      }
    });
  }

  Future<void> _select(OsmPlaceResult place) async {
    final state = context.read<FoodViewUiState>();
    await state.setManualLocation(
      place.latitude,
      place.longitude,
      place.displayName,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _useAutomaticLocation() async {
    final state = context.read<FoodViewUiState>();
    await state.clearManualLocation();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FoodViewUiState>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: AppColors.primaryGreen,
              padding: const EdgeInsets.fromLTRB(14, 10, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Atur Lokasi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FoodViewSearchBar(
                    controller: _searchController,
                    hintText: 'Cari wilayah atau alamat...',
                    showFilterIcon: false,
                    onSubmitted: (_) => _search(),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Text(
                'Lokasi saat ini: ${state.currentAreaName}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textGray,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _search,
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text('Cari alamat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(color: AppColors.primaryGreen),
                  ),
                ),
              ),
            ),
            if (state.hasManualLocation)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: _useAutomaticLocation,
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: const Text('Gunakan lokasi otomatis'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryOrange,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryOrange,
                        strokeWidth: 2.5,
                      ),
                    )
                  : _results.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _error ??
                                  (_hasSearched
                                      ? 'Alamat tidak ditemukan.'
                                      : 'Ketik nama kecamatan, kota, atau alamat '
                                          'lalu tekan "Cari alamat".'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textGray,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                          itemCount: _results.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final place = _results[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.location_on_rounded,
                                color: AppColors.primaryGreen,
                              ),
                              title: Text(
                                place.displayName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                ),
                              ),
                              subtitle: Text(
                                '${place.latitude.toStringAsFixed(4)}, '
                                '${place.longitude.toStringAsFixed(4)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textGray,
                                ),
                              ),
                              onTap: () => _select(place),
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
