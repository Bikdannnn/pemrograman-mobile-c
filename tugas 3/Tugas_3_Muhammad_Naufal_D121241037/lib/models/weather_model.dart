import 'package:flutter/material.dart';

/// Model lokasi kota (untuk kota populer maupun hasil Open-Meteo Geocoding API).
class CityLocation {
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;

  const CityLocation({
    required this.name,
    this.region = '',
    this.country = 'Indonesia',
    required this.latitude,
    required this.longitude,
  });

  String get subtitle {
    final parts = <String>[
      if (region.isNotEmpty && region.toLowerCase() != name.toLowerCase())
        region,
      if (country.isNotEmpty) country,
    ];
    return parts.join(', ');
  }

  factory CityLocation.fromGeocodingJson(Map<String, dynamic> json) {
    return CityLocation(
      name: (json['name'] as String?)?.trim() ?? 'Kota',
      region: (json['admin1'] as String?)?.trim() ?? '',
      country: (json['country'] as String?)?.trim() ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  /// 6 Pilihan Cepat Kota Populer Indonesia.
  static const List<CityLocation> popularCities = [
    CityLocation(
      name: 'Makassar',
      region: 'Sulawesi Selatan',
      country: 'Indonesia',
      latitude: -5.1477,
      longitude: 119.4327,
    ),
    CityLocation(
      name: 'Jakarta',
      region: 'DKI Jakarta',
      country: 'Indonesia',
      latitude: -6.2088,
      longitude: 106.8456,
    ),
    CityLocation(
      name: 'Surabaya',
      region: 'Jawa Timur',
      country: 'Indonesia',
      latitude: -7.2575,
      longitude: 112.7521,
    ),
    CityLocation(
      name: 'Bandung',
      region: 'Jawa Barat',
      country: 'Indonesia',
      latitude: -6.9175,
      longitude: 107.6191,
    ),
    CityLocation(
      name: 'Denpasar',
      region: 'Bali',
      country: 'Indonesia',
      latitude: -8.6705,
      longitude: 115.2126,
    ),
    CityLocation(
      name: 'Yogyakarta',
      region: 'DI Yogyakarta',
      country: 'Indonesia',
      latitude: -7.7956,
      longitude: 110.3695,
    ),
  ];
}

/// Data cuaca real-time saat ini dari Open-Meteo Forecast API.
class CurrentWeather {
  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final double windSpeed;
  final double precipitation;
  final int weatherCode;
  final bool isDay;
  final DateTime fetchedAt;

  const CurrentWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.weatherCode,
    required this.isDay,
    required this.fetchedAt,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: (json['temperature_2m'] as num?)?.toDouble() ?? 0.0,
      apparentTemperature:
          (json['apparent_temperature'] as num?)?.toDouble() ?? 0.0,
      humidity: (json['relative_humidity_2m'] as num?)?.round() ?? 0,
      windSpeed: (json['wind_speed_10m'] as num?)?.toDouble() ?? 0.0,
      precipitation: (json['precipitation'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weather_code'] as num?)?.toInt() ?? 0,
      isDay: ((json['is_day'] as num?)?.toInt() ?? 1) == 1,
      fetchedAt: DateTime.now(),
    );
  }
}

/// Data prakiraan cuaca harian (untuk 7-Day Forecast).
class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double maxTemp;
  final double minTemp;
  final double precipitationSum;

  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.maxTemp,
    required this.minTemp,
    required this.precipitationSum,
  });
}

/// Gabungan data cuaca saat ini & prakiraan 7 hari untuk sebuah kota.
class WeatherBundle {
  final CityLocation city;
  final CurrentWeather current;
  final List<DailyForecast> dailyForecasts;

  const WeatherBundle({
    required this.city,
    required this.current,
    required this.dailyForecasts,
  });
}

/// Metadata tampilan adaptif (label kondisi Bahasa Indonesia, ikon dinamis,
/// serta gradasi warna tema berdasarkan WMO weather_code & siang/malam).
class WeatherVisual {
  final String label;
  final IconData icon;
  final Color iconColor;
  final List<Color> gradientColors;

  const WeatherVisual({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.gradientColors,
  });

  static WeatherVisual fromWmoCode(int code, {bool isDay = true}) {
    if (code == 0) {
      return WeatherVisual(
        label: isDay ? 'Cerah' : 'Cerah (Malam)',
        icon: isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
        iconColor: isDay ? const Color(0xFFFFD54F) : const Color(0xFFE0E7FF),
        gradientColors: isDay
            ? const [Color(0xFF1E88E5), Color(0xFF42A5F5), Color(0xFF64B5F6)]
            : const [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
      );
    }
    if (code == 1 || code == 2) {
      return WeatherVisual(
        label: 'Cerah Berawan',
        icon: isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded,
        iconColor: isDay ? const Color(0xFFFFE082) : const Color(0xFFCBD5E1),
        gradientColors: isDay
            ? const [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF60A5FA)]
            : const [Color(0xFF111827), Color(0xFF1F2937), Color(0xFF374151)],
      );
    }
    if (code == 3) {
      return const WeatherVisual(
        label: 'Mendung',
        icon: Icons.cloud_rounded,
        iconColor: Color(0xFFE2E8F0),
        gradientColors: [
          Color(0xFF334155),
          Color(0xFF475569),
          Color(0xFF64748B),
        ],
      );
    }
    if (code == 45 || code == 48) {
      return const WeatherVisual(
        label: 'Berkabut',
        icon: Icons.foggy,
        iconColor: Color(0xFFE2E8F0),
        gradientColors: [
          Color(0xFF475569),
          Color(0xFF64748B),
          Color(0xFF94A3B8),
        ],
      );
    }
    if (code >= 51 && code <= 57) {
      return const WeatherVisual(
        label: 'Gerimis',
        icon: Icons.grain_rounded,
        iconColor: Color(0xFFBAE6FD),
        gradientColors: [
          Color(0xFF1E3A5F),
          Color(0xFF2B547E),
          Color(0xFF467599),
        ],
      );
    }
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      final isHeavy = code == 65 || code == 82;
      return WeatherVisual(
        label: isHeavy ? 'Hujan Lebat' : 'Hujan',
        icon: Icons.umbrella_rounded,
        iconColor: const Color(0xFF7DD3FC),
        gradientColors: isHeavy
            ? const [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF334155)]
            : const [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF3B82F6)],
      );
    }
    if (code >= 71 && code <= 77 || code == 85 || code == 86) {
      return const WeatherVisual(
        label: 'Salju',
        icon: Icons.ac_unit_rounded,
        iconColor: Colors.white,
        gradientColors: [
          Color(0xFF3B82F6),
          Color(0xFF60A5FA),
          Color(0xFF93C5FD),
        ],
      );
    }
    if (code >= 95) {
      return const WeatherVisual(
        label: 'Badai Petir',
        icon: Icons.thunderstorm_rounded,
        iconColor: Color(0xFFFDE047),
        gradientColors: [
          Color(0xFF1E1B4B),
          Color(0xFF312E81),
          Color(0xFF4338CA),
        ],
      );
    }

    return const WeatherVisual(
      label: 'Berawan',
      icon: Icons.cloud_queue_rounded,
      iconColor: Colors.white,
      gradientColors: [
        Color(0xFF2563EB),
        Color(0xFF3B82F6),
        Color(0xFF60A5FA),
      ],
    );
  }
}
