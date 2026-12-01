/// Helper untuk menentukan, menginferensi, dan mencocokkan kisaran harga
/// restoran maupun menu dengan chip filter pada `FoodViewFilterCard`.
class PriceRangeHelper {
  static const String budget = '<Rp25.000';
  static const String midRange = 'Rp25.000 - Rp100.000';
  static const String premium = '>Rp100.000';

  static const List<String> allRanges = [budget, midRange, premium];

  static const List<String> _premiumKeywords = [
    'fine dining',
    'steak',
    'hotel',
    'lounge',
    'bistro',
    'buffet',
    'all you can eat',
    'ayce',
    'bar',
    'grill',
    'sushi',
    'japanese',
    'korean bbq',
  ];

  static const List<String> _budgetKeywords = [
    'warung',
    'warkop',
    'kaki lima',
    'street',
    'fast food',
    'fast_food',
    'bakso',
    'mie ayam',
    'soto',
    'coto',
    'lalapan',
    'pecel',
    'padang',
    'warteg',
    'kedai',
    'angkringan',
    'jajanan',
    'gorengan',
    'kantin',
  ];

  /// Mengubah string harga seperti `'Rp25.000'` menjadi integer rupiah (`25000`).
  static int? parseRupiah(String rawPrice) {
    final digits = rawPrice.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    final value = int.tryParse(digits);
    if (value == null || value <= 0) return null;
    return value;
  }

  /// Mengelompokkan nominal rupiah ke salah satu bucket filter.
  static String? bucketForAmount(int? amount) {
    if (amount == null || amount <= 0) return null;
    if (amount < 25000) return budget;
    if (amount <= 100000) return midRange;
    return premium;
  }

  /// Menentukan kisaran harga restoran secara dinamis:
  /// 1. Jika restoran memiliki daftar harga menu, gunakan rata-rata harga menunya.
  /// 2. Jika belum memiliki menu (misal dari OSM/Foursquare), inferensi dari nama & kategori.
  static String inferForVenue({
    required String name,
    required String category,
    List<String> menuPrices = const [],
  }) {
    final parsed = menuPrices.map(parseRupiah).whereType<int>().toList();
    if (parsed.isNotEmpty) {
      final avg = parsed.reduce((a, b) => a + b) ~/ parsed.length;
      return bucketForAmount(avg) ?? midRange;
    }

    final text = '$name $category'.toLowerCase();
    if (_premiumKeywords.any(text.contains)) return premium;
    if (_budgetKeywords.any(text.contains)) return budget;
    return midRange;
  }

  /// Mencocokkan restoran terhadap filter harga yang dipilih.
  static bool matchesRestaurantFilter(
    String? filterPrice, {
    required String priceTag,
    required String name,
    required String category,
    List<String> menuPrices = const [],
  }) {
    if (filterPrice == null || filterPrice.isEmpty) return true;
    final effective = priceTag.trim().isNotEmpty
        ? priceTag.trim()
        : inferForVenue(
            name: name,
            category: category,
            menuPrices: menuPrices,
          );
    return effective == filterPrice;
  }

  /// Mencocokkan satu menu terhadap filter harga berdasarkan nominal `rawMenuPrice`.
  static bool matchesMenuFilter(String? filterPrice, String rawMenuPrice) {
    if (filterPrice == null || filterPrice.isEmpty) return true;
    return bucketForAmount(parseRupiah(rawMenuPrice)) == filterPrice;
  }
}
