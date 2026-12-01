import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';

/// Komponen Peta Lokasi Restoran sesuai `Components.svg` & `USER.svg`:
/// - Menampilkan koordinat spesifik tiap restoran menggunakan **OpenStreetMap Tile API** (`flutter_map`).
/// - Ketika diketuk, menampilkan overlay gelap dengan tautan Google Maps.
class FoodViewMapCard extends StatefulWidget {
  final String restaurantName;
  final String address;
  final double latitude;
  final double longitude;
  final String? mapsUrl;
  final double height;

  const FoodViewMapCard({
    super.key,
    required this.restaurantName,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.mapsUrl,
    this.height = 195,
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

    return GestureDetector(
      onTap: () => setState(() => _showOverlay = !_showOverlay),
      child: SizedBox(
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
                onTap: (_, __) =>
                    setState(() => _showOverlay = !_showOverlay),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.mobilec.tugas4.kuliner_kita',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 200,
                      height: 64,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(45),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Text(
                              widget.restaurantName.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFC62828),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(
                            Icons.location_on_rounded,
                            size: 34,
                            color: Color(0xFFD32F2F),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            if (_showOverlay)
              Container(
                color: Colors.black.withAlpha(125),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat ${widget.restaurantName} di Maps',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      resolvedMapsUrl,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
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
}

/// Kartu Kategori Foto Persegi dengan Overlay Judul (`Ayam Semur`) sesuai `Components.svg`.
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
        borderRadius: BorderRadius.circular(10),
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
                  color: AppColors.chipGray,
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: Colors.black26,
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
