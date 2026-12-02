import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/model/weather_forecast.dart';

/// Prakiraan satu lokasi (adm4). `refresh()` memaksa ambil dari jaringan
/// dan, bila gagal, mempertahankan data yang sudah tampil.
class ForecastController extends AsyncNotifier<WeatherForecast> {
  ForecastController(this.adm4);

  final String adm4;

  @override
  Future<WeatherForecast> build() =>
      ref.watch(weatherRepositoryProvider).getForecast(adm4);

  /// Mengembalikan pesan error bila pembaruan gagal total, selain itu null.
  Future<Object?> refresh() async {
    try {
      final f = await ref
          .read(weatherRepositoryProvider)
          .getForecast(adm4, forceRefresh: true);
      state = AsyncData(f);
      return null;
    } catch (e) {
      if (!state.hasValue) state = AsyncError(e, StackTrace.current);
      return e;
    }
  }
}

final forecastProvider = AsyncNotifierProvider.family<ForecastController,
    WeatherForecast, String>(ForecastController.new);
