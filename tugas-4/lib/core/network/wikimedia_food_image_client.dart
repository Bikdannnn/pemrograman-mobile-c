import 'dart:convert';
import 'package:http/http.dart' as http;

/// Client HTTP gratis (tanpa API key, mendukung CORS Web & Android) ke
/// **Wikimedia Commons API** untuk mengambil foto kuliner Indonesia asli
/// yang sesuai dengan nama & kategori restoran ketika OpenStreetMap
/// tidak menyertakan foto tempat tersebut.
class WikimediaFoodImageClient {
  final http.Client _client;
  final Map<String, List<String>> _cache = {};

  WikimediaFoodImageClient({http.Client? client})
      : _client = client ?? http.Client();

  static const Map<String, String> _bucketQueries = {
    'coto': 'Coto Makassar',
    'bakso': 'Bakso Indonesia',
    'soto': 'Soto ayam Indonesia',
    'nasi_goreng': 'Nasi goreng Indonesia',
    'nasi_padang': 'Nasi Padang',
    'nasi_campur': 'Nasi campur Indonesia',
    'ayam': 'Ayam goreng Indonesia',
    'sate': 'Sate ayam Indonesia',
    'mie': 'Mie ayam Indonesia',
    'seafood': 'Ikan bakar Indonesia',
    'martabak': 'Martabak manis',
    'kopi': 'Kopi tubruk Indonesia',
    'cafe': 'Coffee latte art',
    'pizza': 'Pizza margherita',
    'burger': 'Burger fries',
    'roti': 'Bakery bread pastry',
    'umum': 'Nasi rames Indonesia',
  };

  /// Menentukan kategori kuliner Indonesia paling akurat dari nama & kategori restoran.
  static String detectBucket(String name, String category) {
    final text = '$name $category'.toLowerCase();

    if (text.contains('coto') || text.contains('konro') || text.contains('pallubasa')) {
      return 'coto';
    }
    if (text.contains('bakso') || text.contains('pentol')) {
      return 'bakso';
    }
    if (text.contains('soto') || text.contains('sop') || text.contains('rawon')) {
      return 'soto';
    }
    if (text.contains('nasi goreng') || text.contains('nasgor')) {
      return 'nasi_goreng';
    }
    if (text.contains('padang') ||
        text.contains('minang') ||
        text.contains('simpang raya') ||
        text.contains('rendang')) {
      return 'nasi_padang';
    }
    if (text.contains('nasi campur') ||
        text.contains('nasi kuning') ||
        text.contains('nasi uduk') ||
        text.contains('nasi') ||
        text.contains('warteg') ||
        text.contains('warung')) {
      return 'nasi_campur';
    }
    if (text.contains('sate') || text.contains('satay')) {
      return 'sate';
    }
    if (text.contains('ayam') ||
        text.contains('bebek') ||
        text.contains('geprek') ||
        text.contains('lalapan') ||
        text.contains('chicken')) {
      return 'ayam';
    }
    if (text.contains('mie') ||
        text.contains('bakmi') ||
        text.contains('pangsit') ||
        text.contains('ramen') ||
        text.contains('kwetiau') ||
        text.contains('noodle')) {
      return 'mie';
    }
    if (text.contains('seafood') ||
        text.contains('ikan') ||
        text.contains('udang') ||
        text.contains('cumi') ||
        text.contains('kepiting')) {
      return 'seafood';
    }
    if (text.contains('martabak') || text.contains('terang bulan')) {
      return 'martabak';
    }
    if (text.contains('warkop') || text.contains('kopi')) {
      return 'kopi';
    }
    if (text.contains('cafe') ||
        text.contains('coffee') ||
        text.contains('kafe') ||
        text.contains('minuman') ||
        text.contains('teh') ||
        text.contains('boba')) {
      return 'cafe';
    }
    if (text.contains('pizza')) {
      return 'pizza';
    }
    if (text.contains('burger')) {
      return 'burger';
    }
    if (text.contains('bakery') ||
        text.contains('roti') ||
        text.contains('kue') ||
        text.contains('cake') ||
        text.contains('dessert')) {
      return 'roti';
    }
    return 'umum';
  }

  /// Mengambil daftar URL thumbnail JPEG/PNG (lebar 720px) untuk beberapa bucket sekaligus.
  Future<Map<String, List<String>>> fetchBuckets(Iterable<String> buckets) async {
    final unique = buckets.toSet();
    final missing = unique.where((b) => !_cache.containsKey(b)).toList();

    if (missing.isNotEmpty) {
      await Future.wait(missing.map(_fetchSingleBucket));
    }

    return {
      for (final b in unique) b: _cache[b] ?? const [],
    };
  }

  Future<void> _fetchSingleBucket(String bucket) async {
    final searchQuery = _bucketQueries[bucket] ?? _bucketQueries['umum']!;
    try {
      final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
        'action': 'query',
        'generator': 'search',
        'gsrnamespace': '6',
        'gsrsearch': '$searchQuery filetype:bitmap',
        'gsrlimit': '10',
        'prop': 'imageinfo',
        'iiprop': 'url|mime',
        'iiurlwidth': '720',
        'format': 'json',
        'origin': '*',
      });

      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': 'FoodViewMobileApp/1.0'},
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        _cache[bucket] = const [];
        return;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final queryMap = decoded['query'] as Map<String, dynamic>?;
      final pages = queryMap?['pages'] as Map<String, dynamic>?;
      if (pages == null || pages.isEmpty) {
        _cache[bucket] = const [];
        return;
      }

      final urls = <String>[];
      for (final entry in pages.values) {
        if (entry is! Map<String, dynamic>) continue;
        final title = (entry['title'] as String?)?.toLowerCase() ?? '';
        // Hindari ikon, peta, logo, atau diagram
        if (title.contains('logo') ||
            title.contains('map') ||
            title.contains('icon') ||
            title.contains('flag') ||
            title.contains('chart')) {
          continue;
        }
        final infos = entry['imageinfo'] as List<dynamic>?;
        if (infos == null || infos.isEmpty) continue;
        final info = infos.first as Map<String, dynamic>;
        final mime = (info['mime'] as String?)?.toLowerCase() ?? '';
        if (mime != 'image/jpeg' && mime != 'image/png' && mime != 'image/webp') {
          continue;
        }
        final thumbUrl = (info['thumburl'] as String?)?.trim() ?? '';
        final fullUrl = (info['url'] as String?)?.trim() ?? '';
        final resolved = thumbUrl.isNotEmpty ? thumbUrl : fullUrl;
        if (resolved.startsWith('https://')) {
          urls.add(resolved);
        }
      }

      _cache[bucket] = urls;
    } catch (_) {
      _cache[bucket] = const [];
    }
  }
}
