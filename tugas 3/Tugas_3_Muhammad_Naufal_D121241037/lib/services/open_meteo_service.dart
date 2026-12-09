import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

/// Exception ramah pengguna untuk gangguan koneksi / API.
class WeatherApiException implements Exception {
  final String message;
  const WeatherApiException(this.message);

  @override
  String toString() => message;
}

/// Service untuk mengonsumsi **Open-Meteo Forecast API** dan
/// **Open-Meteo Geocoding API** secara gratis tanpa API key.
class OpenMeteoService {
  final http.Client _client;

  OpenMeteoService({http.Client? client}) : _client = client ?? http.Client();

  /// Mengambil data cuaca real-time + prakiraan 7 hari ke depan.
  Future<WeatherBundle> fetchWeather(CityLocation city) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.latitude.toString(),
      'longitude': city.longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum',
      'timezone': 'auto',
      'forecast_days': '7',
    });

    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw WeatherApiException(
          'Server cuaca sedang sibuk (HTTP ${response.statusCode}). Silakan coba lagi.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final currentJson = decoded['current'] as Map<String, dynamic>?;
      final dailyJson = decoded['daily'] as Map<String, dynamic>?;

      if (currentJson == null || dailyJson == null) {
        throw const WeatherApiException(
          'Data cuaca tidak lengkap dari server.',
        );
      }

      final current = CurrentWeather.fromJson(currentJson);

      final times = (dailyJson['time'] as List<dynamic>? ?? const []);
      final codes = (dailyJson['weather_code'] as List<dynamic>? ?? const []);
      final maxTemps =
          (dailyJson['temperature_2m_max'] as List<dynamic>? ?? const []);
      final minTemps =
          (dailyJson['temperature_2m_min'] as List<dynamic>? ?? const []);
      final precipSums =
          (dailyJson['precipitation_sum'] as List<dynamic>? ?? const []);

      final forecasts = <DailyForecast>[];
      for (var i = 0; i < times.length; i++) {
        final parsedDate = DateTime.tryParse(times[i].toString());
        if (parsedDate == null) continue;
        forecasts.add(
          DailyForecast(
            date: parsedDate,
            weatherCode:
                i < codes.length ? (codes[i] as num?)?.toInt() ?? 0 : 0,
            maxTemp: i < maxTemps.length
                ? (maxTemps[i] as num?)?.toDouble() ?? 0.0
                : 0.0,
            minTemp: i < minTemps.length
                ? (minTemps[i] as num?)?.toDouble() ?? 0.0
                : 0.0,
            precipitationSum: i < precipSums.length
                ? (precipSums[i] as num?)?.toDouble() ?? 0.0
                : 0.0,
          ),
        );
      }

      return WeatherBundle(
        city: city,
        current: current,
        dailyForecasts: forecasts,
      );
    } on SocketException {
      throw const WeatherApiException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on TimeoutException {
      throw const WeatherApiException(
        'Koneksi timeout saat mengambil data cuaca. Silakan coba lagi.',
      );
    } on WeatherApiException {
      rethrow;
    } catch (e) {
      throw WeatherApiException(
        'Gagal memuat data cuaca. Pastikan koneksi internet aktif ($e).',
      );
    }
  }

  /// Mencari kota di Indonesia maupun mancanegara lewat Open-Meteo Geocoding API.
  Future<List<CityLocation>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmed,
      'count': '10',
      'language': 'id',
      'format': 'json',
    });

    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw WeatherApiException(
          'Gagal mencari kota (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final results = (decoded['results'] as List<dynamic>?) ?? const [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(CityLocation.fromGeocodingJson)
          .toList();
    } on SocketException {
      throw const WeatherApiException(
        'Offline — tidak dapat mencari kota tanpa koneksi internet.',
      );
    } on TimeoutException {
      throw const WeatherApiException(
        'Pencarian kota timeout. Coba lagi sebentar.',
      );
    } on WeatherApiException {
      rethrow;
    } catch (_) {
      throw const WeatherApiException(
        'Terjadi kesalahan saat mencari kota.',
      );
    }
  }
}
