import 'dart:async';
import 'package:flutter/material.dart';
import '../models/weather_model.dart';
import '../services/open_meteo_service.dart';

/// Layar utama aplikasi cuaca real-time berbasis Open-Meteo REST API.
class WeatherHomeScreen extends StatefulWidget {
  final OpenMeteoService? service;

  const WeatherHomeScreen({super.key, this.service});

  @override
  State<WeatherHomeScreen> createState() => _WeatherHomeScreenState();
}

class _WeatherHomeScreenState extends State<WeatherHomeScreen> {
  late final OpenMeteoService _service;

  CityLocation _selectedCity = CityLocation.popularCities.first; // Makassar
  WeatherBundle? _weather;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OpenMeteoService();
    _loadWeather(_selectedCity);
  }

  Future<void> _loadWeather(CityLocation city, {bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _selectedCity = city;
      });
    } else {
      setState(() {
        _errorMessage = null;
        _selectedCity = city;
      });
    }

    try {
      final result = await _service.fetchWeather(city);
      if (!mounted) return;
      setState(() {
        _weather = result;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _openCitySearchSheet() {
    showModalBottomSheet<CityLocation>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CitySearchSheet(service: _service),
    ).then((picked) {
      if (picked != null) {
        _loadWeather(picked);
      }
    });
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _formatIndonesianDay(DateTime date, int index) {
    if (index == 0) return 'Hari Ini';
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = days[(date.weekday - 1).clamp(0, 6)];
    final monthName = months[(date.month - 1).clamp(0, 11)];
    return '$dayName, ${date.day} $monthName';
  }

  @override
  Widget build(BuildContext context) {
    final visual = _weather != null
        ? WeatherVisual.fromWmoCode(
            _weather!.current.weatherCode,
            isDay: _weather!.current.isDay,
          )
        : WeatherVisual.fromWmoCode(1, isDay: true);

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: visual.gradientColors,
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: visual.gradientColors.first,
            backgroundColor: Colors.white,
            onRefresh: () => _loadWeather(_selectedCity, silent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                // Top Bar: Brand + Cari Kota + Refresh
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(38),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.cloud_outlined,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CuacaKita',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            'Open-Meteo Real-Time',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _HeaderIconButton(
                      icon: Icons.search_rounded,
                      tooltip: 'Cari Kota',
                      onTap: _openCitySearchSheet,
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Perbarui Cuaca',
                      onTap: () => _loadWeather(_selectedCity),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Pilihan Cepat 6 Kota Populer
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: CityLocation.popularCities.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final city = CityLocation.popularCities[index];
                      final isSelected =
                          city.name.toLowerCase() ==
                          _selectedCity.name.toLowerCase();
                      return GestureDetector(
                        onTap: () => _loadWeather(city),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white
                                : Colors.white.withAlpha(38),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withAlpha(
                                isSelected ? 255 : 70,
                              ),
                            ),
                          ),
                          child: Text(
                            city.name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? visual.gradientColors.first
                                  : Colors.white,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Konten Utama: Loading / Error / Data Cuaca
                if (_isLoading && _weather == null)
                  _buildLoadingState()
                else if (_errorMessage != null && _weather == null)
                  _buildErrorCard(_errorMessage!)
                else if (_weather != null) ...[
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildInlineErrorBanner(_errorMessage!),
                    ),
                  _buildHeroWeatherCard(_weather!, visual),
                  const SizedBox(height: 14),
                  _buildMetricsRow(_weather!.current),
                  const SizedBox(height: 16),
                  _buildSevenDayForecastCard(_weather!.dailyForecasts),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withAlpha(55)),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2.8,
          ),
          const SizedBox(height: 16),
          Text(
            'Memuat cuaca real-time ${_selectedCity.name}...',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(35),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withAlpha(65)),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(45),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Gagal Memuat Data Cuaca',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Colors.white70,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => _loadWeather(_selectedCity),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Coba Lagi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1E3A8A),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent.withAlpha(215),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 11.5, color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () => _loadWeather(_selectedCity),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroWeatherCard(WeatherBundle bundle, WeatherVisual visual) {
    final current = bundle.current;
    final today =
        bundle.dailyForecasts.isNotEmpty ? bundle.dailyForecasts.first : null;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(34),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withAlpha(65)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 16,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  bundle.city.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (bundle.city.subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              bundle.city.subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                visual.icon,
                size: 74,
                color: visual.iconColor,
              ),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${current.temperature.round()}°C',
                    style: const TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(42),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      visual.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              Text(
                'Terasa seperti ${current.apparentTemperature.round()}°C',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              if (today != null)
                Text(
                  'Min ${today.minTemp.round()}° • Maks ${today.maxTemp.round()}°',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Colors.white70,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Diperbarui pukul ${_formatTime(current.fetchedAt)} • Tarik ke bawah untuk refresh',
            style: const TextStyle(
              fontSize: 10.5,
              color: Colors.white60,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(CurrentWeather current) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            icon: Icons.water_drop_rounded,
            label: 'Kelembapan',
            value: '${current.humidity}%',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            icon: Icons.air_rounded,
            label: 'Angin',
            value: '${current.windSpeed.toStringAsFixed(1)} km/h',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            icon: Icons.umbrella_outlined,
            label: 'Curah Hujan',
            value: '${current.precipitation.toStringAsFixed(1)} mm',
          ),
        ),
      ],
    );
  }

  Widget _buildSevenDayForecastCard(List<DailyForecast> forecasts) {
    if (forecasts.isEmpty) return const SizedBox.shrink();

    final globalMin =
        forecasts.map((f) => f.minTemp).reduce((a, b) => a < b ? a : b);
    final globalMax =
        forecasts.map((f) => f.maxTemp).reduce((a, b) => a > b ? a : b);
    final span = (globalMax - globalMin).abs() < 0.1 ? 1.0 : (globalMax - globalMin);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withAlpha(60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                size: 16,
                color: Colors.white,
              ),
              SizedBox(width: 7),
              Text(
                'Prakiraan 7 Hari ke Depan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < forecasts.length; i++) ...[
            if (i > 0)
              Divider(height: 1, color: Colors.white.withAlpha(35)),
            _ForecastRow(
              dayLabel: _formatIndonesianDay(forecasts[i].date, i),
              forecast: forecasts[i],
              globalMin: globalMin,
              span: span,
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(55)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 21),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastRow extends StatelessWidget {
  final String dayLabel;
  final DailyForecast forecast;
  final double globalMin;
  final double span;

  const _ForecastRow({
    required this.dayLabel,
    required this.forecast,
    required this.globalMin,
    required this.span,
  });

  @override
  Widget build(BuildContext context) {
    final visual = WeatherVisual.fromWmoCode(forecast.weatherCode);
    final startFrac = ((forecast.minTemp - globalMin) / span).clamp(0.0, 1.0);
    final endFrac = ((forecast.maxTemp - globalMin) / span).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  visual.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Icon(visual.icon, size: 22, color: visual.iconColor),
          const SizedBox(width: 8),
          if (forecast.precipitationSum > 0)
            SizedBox(
              width: 42,
              child: Text(
                '${forecast.precipitationSum.toStringAsFixed(0)}mm',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFBAE6FD),
                ),
              ),
            )
          else
            const SizedBox(width: 42),
          Text(
            '${forecast.minTemp.round()}°',
            style: const TextStyle(
              fontSize: 12.5,
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalW = constraints.maxWidth;
                final left = totalW * startFrac;
                final width =
                    (totalW * (endFrac - startFrac)).clamp(10.0, totalW);
                return Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(45),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Positioned(
                      left: left.clamp(0.0, (totalW - width).clamp(0.0, totalW)),
                      width: width,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF93C5FD), Color(0xFFFDE047)],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 30,
            child: Text(
              '${forecast.maxTemp.round()}°',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal Bottom Sheet untuk mencari kota di Indonesia maupun mancanegara
/// menggunakan Open-Meteo Geocoding API.
class _CitySearchSheet extends StatefulWidget {
  final OpenMeteoService service;

  const _CitySearchSheet({required this.service});

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<CityLocation> _results = const [];
  bool _isSearching = false;
  bool _hasSearched = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = const [];
        _hasSearched = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () {
      _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().length < 2) return;
    setState(() {
      _isSearching = true;
      _error = null;
      _hasSearched = true;
    });
    try {
      final list = await widget.service.searchCities(query);
      if (!mounted) return;
      setState(() {
        _results = list;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Cari Kota (Indonesia & Mancanegara)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Didukung oleh Open-Meteo Geocoding API',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: _runSearch,
            decoration: InputDecoration(
              hintText: 'Ketik nama kota (mis. Makassar, Tokyo, London)...',
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _controller.clear();
                        _onQueryChanged('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              size: 36,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => _runSearch(_controller.text),
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    : _hasSearched && _results.isEmpty
                        ? const Center(
                            child: Text(
                              'Kota tidak ditemukan. Coba ejaan lain.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _hasSearched
                                ? _results.length
                                : CityLocation.popularCities.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, idx) {
                              final city = _hasSearched
                                  ? _results[idx]
                                  : CityLocation.popularCities[idx];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Icon(
                                    Icons.location_city_rounded,
                                    size: 19,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                                title: Text(
                                  city.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                subtitle: Text(
                                  city.subtitle.isNotEmpty
                                      ? city.subtitle
                                      : '${city.latitude.toStringAsFixed(2)}, ${city.longitude.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 14,
                                  color: Color(0xFF94A3B8),
                                ),
                                onTap: () => Navigator.of(context).pop(city),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
