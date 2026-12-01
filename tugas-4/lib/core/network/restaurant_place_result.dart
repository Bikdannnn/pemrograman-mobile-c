/// Hasil pencarian tempat/restoran dari API eksternal.
/// Dipakai formulir pemilik untuk mengisi data restoran secara otomatis.
class RestaurantPlaceResult {
  final String name;
  final String address;
  final String category;
  final String hours;
  final String phone;
  final String imageUrl;
  final double latitude;
  final double longitude;
  final String source;

  const RestaurantPlaceResult({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.category = '',
    this.hours = '',
    this.phone = '',
    this.imageUrl = '',
    this.source = '',
  });
}
