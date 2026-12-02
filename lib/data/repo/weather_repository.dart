import 'dart:convert';

import '../../core/weather_exception.dart';
import '../api/bmkg_api.dart';
import '../model/weather_forecast.dart';
import 'forecast_cache.dart';

class WeatherRepository {
  WeatherRepository({
    required this.api,
    required this.cache,
    this.freshFor = const Duration(minutes: 45),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final BmkgApi api;
  final ForecastCache cache;

  /// Cache dianggap segar selama durasi ini (PRD: 30–60 menit).
  final Duration freshFor;
  final DateTime Function() _clock;

  /// Batas waktu keseluruhan satu permintaan (termasuk retry).
  static const requestDeadline = Duration(seconds: 15);

  /// Ambil prakiraan. Pakai cache jika masih segar kecuali [forceRefresh].
  /// Jika jaringan gagal dan ada cache lama, kembalikan cache (fromCache).
  Future<WeatherForecast> getForecast(
    String adm4, {
    bool forceRefresh = false,
  }) async {
    final cached = await cache.read(adm4);
    if (cached != null && !forceRefresh) {
      final age = _clock().difference(cached.savedAt);
      if (age < freshFor) {
        final parsed = _tryParse(cached);
        if (parsed != null) return parsed;
      }
    }
    try {
      // Batas total: DNS/koneksi bisa menggantung (mis. mode pesawat).
      final body = await api.fetchForecastRaw(adm4).timeout(
        requestDeadline,
        onTimeout: () => throw const WeatherException(WeatherErrorType.timeout),
      );
      final forecast = _parse(body, _clock());
      await cache.write(adm4, body, _clock());
      return forecast;
    } on WeatherException catch (e) {
      if (e.type != WeatherErrorType.notFound && cached != null) {
        final stale = _tryParse(cached);
        if (stale != null) return stale.copyWith(offline: true);
      }
      rethrow;
    }
  }

  WeatherForecast? _tryParse(CachedBody c) {
    try {
      return _parse(c.body, c.savedAt, fromCache: true);
    } on WeatherException {
      return null;
    }
  }

  WeatherForecast _parse(String body, DateTime at, {bool fromCache = false}) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) {
        throw const WeatherException(WeatherErrorType.empty);
      }
      if (json['error'] != null) {
        throw WeatherException(WeatherErrorType.notFound, '${json['error']}');
      }
      return WeatherForecast.fromJson(
        json,
        fetchedAt: at,
        fromCache: fromCache,
      );
    } on FormatException catch (e) {
      throw WeatherException(WeatherErrorType.empty, e.message);
    }
  }
}
