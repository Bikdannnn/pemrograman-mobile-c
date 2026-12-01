import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';

/// Komponen Peta Lokasi Restoran menggunakan OpenStreetMap Tile API (`flutter_map`)
/// dengan desain pin hijau tua `#183A1D` dan tombol pill putih `Lihat di Maps`.
class FoodViewMapCard extends StatefulWidget {
  final String restaurantName;
  final String address;
  final double latitude;
  final double longitude;
  final String? mapsUrl;
  final double height;
  final Widget? topLeftOverlay;
  final Widget? topRightOverlay;

  const FoodViewMapCard({
    super.key,
    required this.restaurantName,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.mapsUrl,
    this.height = 230,
    this.topLeftOverlay,
    this.topRightOverlay,
  });

  @override
  State<FoodViewMapCard> createState() => _FoodViewMapCardState();
}

class _FoodViewMapCardState extends State<FoodViewMapCard> {
  bool _showOverlay = false;

  @override
  Widget build(BuildContext context) {
    final center = LatLng(widget.latitude, widget.longitude);
    final customUrl = widget.mapsUrl?.trim() ?? '';
    final resolvedMapsUrl = customUrl.isNotEmpty
        ? customUrl
        : 'https://www.google.com/maps/search/?api=1&query='
            '${widget.latitude},${widget.longitude}';

    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            key: ValueKey('${widget.latitude}_${widget.longitude}'),
            options: MapOptions(
              initialCenter: center,
              initialZoom: 15.2,
              onTap: (_, __) => setState(() => _showOverlay = !_showOverlay),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.mobilec.tugas4.kuliner_kita',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: center,
                    width: 220,
                    height: 62,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: AppShadows.floating,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.restaurant_rounded,
                                size: 12,
                                color: AppColors.primaryOrange,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  widget.restaurantName.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 20,
                          color: AppColors.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Vignette halus di bagian bawah peta
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 56,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.primaryGreen.withAlpha(80),
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (widget.topLeftOverlay != null)
            Positioned(
              top: 12,
              left: 14,
              child: widget.topLeftOverlay!,
            ),

          if (widget.topRightOverlay != null)
            Positioned(
              top: 12,
              right: 14,
              child: widget.topRightOverlay!,
            ),

          // Tombol pill putih "Lihat di Maps" di kanan bawah peta
          Positioned(
            right: 14,
            bottom: 12,
            child: GestureDetector(
              onTap: () => setState(() => _showOverlay = !_showOverlay),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.subtle,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      size: 14,
                      color: AppColors.warmBrown,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Lihat di Maps',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (_showOverlay)
            GestureDetector(
              onTap: () => setState(() => _showOverlay = false),
              child: Container(
                color: Colors.black.withAlpha(140),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat ${widget.restaurantName} di Maps',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      resolvedMapsUrl,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu Kategori Foto Persegi dengan Overlay Judul (dipertahankan untuk kompatibilitas).
class FoodViewCategoryOverlayCard extends StatefulWidget {
  final String title;
  final String imageAsset;
  final VoidCallback? onTap;

  const FoodViewCategoryOverlayCard({
    super.key,
    required this.title,
    required this.imageAsset,
    this.onTap,
  });

  @override
  State<FoodViewCategoryOverlayCard> createState() =>
      _FoodViewCategoryOverlayCardState();
}

class _FoodViewCategoryOverlayCardState
    extends State<FoodViewCategoryOverlayCard> {
  bool _showOverlay = true;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() => _showOverlay = !_showOverlay);
        widget.onTap?.call();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                widget.imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.softSage,
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              if (_showOverlay)
                Container(
                  color: Colors.black.withAlpha(110),
                  alignment: Alignment.center,
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
