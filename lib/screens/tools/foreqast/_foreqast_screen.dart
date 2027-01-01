import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/utils/app_error_logger.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';

// -----------------------------------------------------------------------------
// Models
// -----------------------------------------------------------------------------

class ForecastException implements Exception {
  const ForecastException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ForecastLocation {
  const ForecastLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region = '',
  });

  final String name;
  final String region;
  final double latitude;
  final double longitude;
}

class CurrentWeather {
  const CurrentWeather({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
  });

  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed; // km/h
  final int weatherCode;
  final bool isDay;
}

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.precipitationProbability,
    required this.isDay,
  });

  final DateTime time;
  final double temperature;
  final int weatherCode;
  final int precipitationProbability;
  final bool isDay;
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.weatherCode,
    required this.high,
    required this.low,
    required this.precipitationProbability,
    required this.sunrise,
    required this.sunset,
    required this.uvIndex,
  });

  final DateTime date;
  final int weatherCode;
  final double high;
  final double low;
  final int precipitationProbability;
  final DateTime sunrise;
  final DateTime sunset;
  final double uvIndex;
}

class Forecast {
  const Forecast({
    required this.location,
    required this.current,
    required this.hourly,
    required this.daily,
  });

  final ForecastLocation location;
  final CurrentWeather current;
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;
}

// -----------------------------------------------------------------------------
// Data (Open-Meteo: free, no API key)
// -----------------------------------------------------------------------------

class WeatherRepository {
  WeatherRepository(this._dio);

  final Dio _dio;

  Future<Forecast> fetchForecast(ForecastLocation location) async {
    final json = await _getJson(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${location.latitude}',
        'longitude': '${location.longitude}',
        'current':
            'temperature_2m,apparent_temperature,relative_humidity_2m,'
            'weather_code,wind_speed_10m,is_day',
        'hourly':
            'temperature_2m,precipitation_probability,weather_code,is_day',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,'
            'precipitation_probability_max,sunrise,sunset,uv_index_max',
        'timezone': 'auto',
        'forecast_days': '7',
      }),
    );

    try {
      return _parse(location, json);
    } on TypeError {
      throw const ForecastException('Received unexpected weather data.');
    }
  }

  Future<List<ForecastLocation>> searchPlaces(String query) async {
    final json = await _getJson(
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': query,
        'count': '6',
        'language': 'en',
        'format': 'json',
      }),
    );

    final results = (json['results'] as List?) ?? const [];
    return results.map((item) {
      final place = item as Map<String, dynamic>;
      final region = [
        place['admin1'],
        place['country'],
      ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

      return ForecastLocation(
        name: place['name'] as String,
        region: region,
        latitude: (place['latitude'] as num).toDouble(),
        longitude: (place['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _dio.getUri<dynamic>(uri);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ForecastException('Received unexpected weather data.');
      }
      return data;
    } on DioException catch (error) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw const ForecastException(
            'The request timed out. Check your connection and try again.',
          );
        case DioExceptionType.connectionError:
          throw const ForecastException(
            'No connection. Check your internet and try again.',
          );
        case DioExceptionType.badResponse:
          throw ForecastException(
            'Weather service error (${error.response?.statusCode}). '
            'Please try again.',
          );
        default:
          throw const ForecastException('Could not load the weather data.');
      }
    }
  }

  static double _toDouble(Object? value) => (value as num?)?.toDouble() ?? 0;
  static int _toInt(Object? value) => (value as num?)?.round() ?? 0;

  static Forecast _parse(ForecastLocation location, Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;

    // Times are local to the forecast location (timezone=auto).
    final now = DateTime.parse(current['time'] as String);
    final startOfHour = DateTime(now.year, now.month, now.day, now.hour);

    final hourTimes = hourly['time'] as List;
    final hourTemps = hourly['temperature_2m'] as List;
    final hourCodes = hourly['weather_code'] as List;
    final hourRain = hourly['precipitation_probability'] as List;
    final hourIsDay = hourly['is_day'] as List;

    final hours = <HourlyWeather>[];
    for (var i = 0; i < hourTimes.length && hours.length < 24; i++) {
      final time = DateTime.parse(hourTimes[i] as String);
      if (time.isBefore(startOfHour)) continue;
      hours.add(
        HourlyWeather(
          time: time,
          temperature: _toDouble(hourTemps[i]),
          weatherCode: _toInt(hourCodes[i]),
          precipitationProbability: _toInt(hourRain[i]),
          isDay: _toInt(hourIsDay[i]) == 1,
        ),
      );
    }

    final dayDates = daily['time'] as List;
    final dayCodes = daily['weather_code'] as List;
    final dayHigh = daily['temperature_2m_max'] as List;
    final dayLow = daily['temperature_2m_min'] as List;
    final dayRain = daily['precipitation_probability_max'] as List;
    final daySunrise = daily['sunrise'] as List;
    final daySunset = daily['sunset'] as List;
    final dayUv = daily['uv_index_max'] as List;

    final days = [
      for (var i = 0; i < dayDates.length; i++)
        DailyWeather(
          date: DateTime.parse(dayDates[i] as String),
          weatherCode: _toInt(dayCodes[i]),
          high: _toDouble(dayHigh[i]),
          low: _toDouble(dayLow[i]),
          precipitationProbability: _toInt(dayRain[i]),
          sunrise: DateTime.parse(daySunrise[i] as String),
          sunset: DateTime.parse(daySunset[i] as String),
          uvIndex: _toDouble(dayUv[i]),
        ),
    ];

    return Forecast(
      location: location,
      current: CurrentWeather(
        temperature: _toDouble(current['temperature_2m']),
        feelsLike: _toDouble(current['apparent_temperature']),
        humidity: _toInt(current['relative_humidity_2m']),
        windSpeed: _toDouble(current['wind_speed_10m']),
        weatherCode: _toInt(current['weather_code']),
        isDay: _toInt(current['is_day']) == 1,
      ),
      hourly: hours,
      daily: days,
    );
  }
}

Future<ForecastLocation> _resolveDeviceLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ForecastException(
        'Location services are turned off. Turn them on or search for a city.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const ForecastException(
        'Location permission is blocked. Enable it in the app settings or '
        'search for a city.',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const ForecastException(
        'Location permission was denied. Search for a city instead.',
      );
    }

    // Last known position as a fallback if a fresh fix takes too long
    // (common on emulators and indoors).
    Position? lastKnown;
    try {
      lastKnown = await Geolocator.getLastKnownPosition();
    } catch (_) {
      // Not supported on every platform; ignore.
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } on TimeoutException {
      position = lastKnown;
    }

    if (position == null) {
      throw const ForecastException(
        'Could not get your location. Try again or search for a city.',
      );
    }

    return ForecastLocation(
      name: 'Current location',
      latitude: position.latitude,
      longitude: position.longitude,
    );
  } on PermissionDeniedException {
    throw const ForecastException(
      'Location permission was denied. Search for a city instead.',
    );
  } on LocationServiceDisabledException {
    throw const ForecastException(
      'Location services are turned off. Turn them on or search for a city.',
    );
  } on PermissionDefinitionsNotFoundException {
    throw const ForecastException(
      'Location permission is missing from the app configuration '
      '(AndroidManifest.xml / Info.plist). Add it and rebuild the app.',
    );
  } on PermissionRequestInProgressException {
    throw const ForecastException(
      'A location permission request is already open. Answer it, then try again.',
    );
  }
}

// -----------------------------------------------------------------------------
// Providers
// -----------------------------------------------------------------------------

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(dio.close);
  return WeatherRepository(dio);
});

/// The city picked by the user. null means "use the device location".
class SelectedLocationNotifier extends Notifier<ForecastLocation?> {
  @override
  ForecastLocation? build() => null;

  void select(ForecastLocation? location) => state = location;
}

final selectedLocationProvider =
    NotifierProvider<SelectedLocationNotifier, ForecastLocation?>(
      SelectedLocationNotifier.new,
    );

final forecastProvider = FutureProvider.autoDispose<Forecast>((ref) async {
  final repository = ref.watch(weatherRepositoryProvider);
  final selected = ref.watch(selectedLocationProvider);
  final location = selected ?? await _resolveDeviceLocation();
  return repository.fetchForecast(location);
});

// -----------------------------------------------------------------------------
// Helpers
// -----------------------------------------------------------------------------

({String label, IconData icon}) _condition(int code, {required bool isDay}) {
  switch (code) {
    case 0:
      return (
        label: 'Clear sky',
        icon: isDay ? Icons.wb_sunny : Icons.nightlight_round,
      );
    case 1:
      return (
        label: 'Mainly clear',
        icon: isDay ? Icons.wb_sunny : Icons.nightlight_round,
      );
    case 2:
      return (
        label: 'Partly cloudy',
        icon: isDay ? Icons.wb_cloudy : Icons.nights_stay,
      );
    case 3:
      return (label: 'Overcast', icon: Icons.cloud);
    case 45:
    case 48:
      return (label: 'Fog', icon: Icons.foggy);
    case 51:
    case 53:
    case 55:
      return (label: 'Drizzle', icon: Icons.grain);
    case 56:
    case 57:
      return (label: 'Freezing drizzle', icon: Icons.grain);
    case 61:
      return (label: 'Light rain', icon: Icons.water_drop);
    case 63:
      return (label: 'Rain', icon: Icons.water_drop);
    case 65:
      return (label: 'Heavy rain', icon: Icons.water_drop);
    case 66:
    case 67:
      return (label: 'Freezing rain', icon: Icons.water_drop);
    case 71:
    case 73:
    case 75:
      return (label: 'Snow', icon: Icons.ac_unit);
    case 77:
      return (label: 'Snow grains', icon: Icons.ac_unit);
    case 80:
    case 81:
    case 82:
      return (label: 'Rain showers', icon: Icons.umbrella);
    case 85:
    case 86:
      return (label: 'Snow showers', icon: Icons.cloudy_snowing);
    case 95:
      return (label: 'Thunderstorm', icon: Icons.thunderstorm);
    case 96:
    case 99:
      return (label: 'Thunderstorm with hail', icon: Icons.thunderstorm);
    default:
      return (label: 'Unknown', icon: Icons.help_outline);
  }
}

Color _conditionColor(int code, bool isDay, ColorScheme scheme) {
  final isSunny = code <= 1 && isDay;
  final isStorm = code >= 95;
  return isSunny || isStorm ? AppColors.warningLight : scheme.primary;
}

String _formatHour(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour ${time.hour < 12 ? 'AM' : 'PM'}';
}

String _formatTime(DateTime time) {
  final minute = time.minute.toString().padLeft(2, '0');
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

// -----------------------------------------------------------------------------
// Screen
// -----------------------------------------------------------------------------

class ForeQastScreen extends ConsumerWidget {
  const ForeQastScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(forecastProvider);
    await ref.read(forecastProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecast = ref.watch(forecastProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.cloud_rounded,
          segments: [
            TitleSegment.foreground('Fore'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('ast'),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(selectedLocationProvider.notifier).select(null);
                      ref.invalidate(forecastProvider);
                    },
                    icon: const Icon(Icons.my_location),
                    label: const Text('My location'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _LocationSearchSheet.show(context),
                    icon: const Icon(Icons.search),
                    label: const Text('Search city'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (forecast.isLoading && forecast.hasValue)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: forecast.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) {
                logDebugError(
                  error,
                  context: 'ForeQast.load',
                  stackTrace: stackTrace,
                );
                return _ErrorView(
                  message: error is ForecastException
                      ? error.message
                      : 'Something went wrong loading the forecast.',
                  details: kDebugMode && error is! ForecastException
                      ? '[DEBUG] ${error.runtimeType}: $error'
                      : null,
                  onRetry: () => ref.invalidate(forecastProvider),
                  onSearch: () => _LocationSearchSheet.show(context),
                );
              },
              data: (data) => RefreshIndicator(
                onRefresh: () => _refresh(ref),
                child: _ForecastBody(forecast: data),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastBody extends StatelessWidget {
  const _ForecastBody({required this.forecast});

  final Forecast forecast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final today = forecast.daily.first;
    final current = forecast.current;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        _CurrentPanel(forecast: forecast),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.water_drop_outlined,
                label: 'Humidity',
                value: '${current.humidity}%',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.air,
                label: 'Wind',
                value: '${current.windSpeed.round()} km/h',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.umbrella_outlined,
                label: 'Rain chance',
                value: '${today.precipitationProbability}%',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.wb_sunny_outlined,
                label: 'UV index',
                value: today.uvIndex.round().toString(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.wb_twilight,
                label: 'Sunrise',
                value: _formatTime(today.sunrise),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.nights_stay_outlined,
                label: 'Sunset',
                value: _formatTime(today.sunset),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Next 24 hours', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: forecast.hourly.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) =>
                _HourCard(hour: forecast.hourly[index], isNow: index == 0),
          ),
        ),
        const SizedBox(height: 24),
        Text('7-day forecast', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        _DailyPanel(days: forecast.daily),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Widgets
// -----------------------------------------------------------------------------

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: child,
    );
  }
}

class _CurrentPanel extends StatelessWidget {
  const _CurrentPanel({required this.forecast});

  final Forecast forecast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final current = forecast.current;
    final today = forecast.daily.first;
    final condition = _condition(current.weatherCode, isDay: current.isDay);
    final location = forecast.location;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.place, color: scheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  location.name,
                  style: textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (location.region.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 24),
              child: Text(location.region, style: textTheme.bodyMedium),
            ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${current.temperature.round()}°',
                style: AppTypography.mono(
                  fontSize: 72,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2,
                  color: scheme.onSurface,
                ).copyWith(height: 1),
              ),
              const Spacer(),
              Icon(
                condition.icon,
                size: 72,
                color: _conditionColor(
                  current.weatherCode,
                  current.isDay,
                  scheme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(condition.label, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Feels like ${current.feelsLike.round()}°  ·  '
            'H ${today.high.round()}°  L ${today.low.round()}°',
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _HourCard extends StatelessWidget {
  const _HourCard({required this.hour, required this.isNow});

  final HourlyWeather hour;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final condition = _condition(hour.weatherCode, isDay: hour.isDay);
    final rain = hour.precipitationProbability;

    return SizedBox(
      width: 64,
      child: _Panel(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isNow ? 'Now' : _formatHour(hour.time),
              style: theme.textTheme.bodyMedium,
            ),
            Icon(
              condition.icon,
              size: 24,
              color: _conditionColor(hour.weatherCode, hour.isDay, scheme),
            ),
            Text(
              '${hour.temperature.round()}°',
              style: AppTypography.mono(
                fontSize: 15,
                letterSpacing: 0,
                color: scheme.onSurface,
              ),
            ),
            Text(
              rain >= 10 ? '$rain%' : '',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyPanel extends StatelessWidget {
  const _DailyPanel({required this.days});

  final List<DailyWeather> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final weekMin = days.map((d) => d.low).reduce(math.min);
    final weekMax = days.map((d) => d.high).reduce(math.max);

    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outline),
            _DailyRow(
              day: days[i],
              label: i == 0 ? 'Today' : _weekdays[days[i].date.weekday - 1],
              weekMin: weekMin,
              weekMax: weekMax,
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyRow extends StatelessWidget {
  const _DailyRow({
    required this.day,
    required this.label,
    required this.weekMin,
    required this.weekMax,
  });

  final DailyWeather day;
  final String label;
  final double weekMin;
  final double weekMax;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final condition = _condition(day.weatherCode, isDay: true);
    final rain = day.precipitationProbability;

    final tempStyle = AppTypography.mono(fontSize: 14, letterSpacing: 0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(label, style: theme.textTheme.titleMedium),
          ),
          Icon(
            condition.icon,
            size: 24,
            color: _conditionColor(day.weatherCode, true, scheme),
          ),
          SizedBox(
            width: 38,
            child: Text(
              rain >= 10 ? '$rain%' : '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '${day.low.round()}°',
              textAlign: TextAlign.right,
              style: tempStyle.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TempRangeBar(
              low: day.low,
              high: day.high,
              min: weekMin,
              max: weekMax,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 32,
            child: Text(
              '${day.high.round()}°',
              style: tempStyle.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows where a day's low/high sit within the whole week's range.
class _TempRangeBar extends StatelessWidget {
  const _TempRangeBar({
    required this.low,
    required this.high,
    required this.min,
    required this.max,
  });

  final double low;
  final double high;
  final double min;
  final double max;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final span = max - min == 0 ? 1.0 : max - min;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final width = math.max(((high - low) / span) * totalWidth, 6.0);
        final left = (((low - min) / span) * totalWidth)
            .clamp(0.0, math.max(totalWidth - width, 0.0))
            .toDouble();

        return SizedBox(
          height: 6,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.outline.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                left: left,
                width: width,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [scheme.secondary, scheme.primary],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onSearch,
    this.details,
  });

  final String message;
  final String? details;
  final VoidCallback onRetry;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (details != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                details!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onSearch,
              child: const Text('Search city'),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// City search
// -----------------------------------------------------------------------------

class _LocationSearchSheet extends ConsumerStatefulWidget {
  const _LocationSearchSheet();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _LocationSearchSheet(),
    );
  }

  @override
  ConsumerState<_LocationSearchSheet> createState() =>
      _LocationSearchSheetState();
}

class _LocationSearchSheetState extends ConsumerState<_LocationSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<ForecastLocation> _results = const [];
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _error;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();

    if (query.length < 2) {
      _requestId++;
      setState(() {
        _results = const [];
        _isLoading = false;
        _hasSearched = false;
        _error = null;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 400), () => _search(query));
  }

  Future<void> _search(String query) async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await ref
          .read(weatherRepositoryProvider)
          .searchPlaces(query);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = results;
        _isLoading = false;
        _hasSearched = true;
      });
    } on ForecastException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  void _select(ForecastLocation location) {
    ref.read(selectedLocationProvider.notifier).select(location);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              decoration: const InputDecoration(
                hintText: 'Search city',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading) const LinearProgressIndicator(minHeight: 2),
            if (_error != null) Text(_error!, style: textTheme.bodyLarge),
            if (_hasSearched &&
                !_isLoading &&
                _error == null &&
                _results.isEmpty)
              Text('No matching places.', style: textTheme.bodyLarge),
            if (_results.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final place = _results[index];
                    return ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(place.name),
                      subtitle: place.region.isEmpty
                          ? null
                          : Text(place.region),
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
