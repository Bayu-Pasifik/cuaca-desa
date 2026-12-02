import 'package:dio/dio.dart';

import '../../core/weather_exception.dart';

/// Klien HTTP untuk API publik BMKG. Hanya mengembalikan badan respons mentah.
class BmkgApi {
  BmkgApi({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.bmkg.go.id/publik',
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                responseType: ResponseType.plain,
                validateStatus: (_) => true,
              ),
            );

  final Dio _dio;
  static const int _maxRetry = 2;

  /// Ambil JSON mentah prakiraan untuk [adm4], dengan retry untuk
  /// kegagalan jaringan/server.
  Future<String> fetchForecastRaw(String adm4) async {
    if (!RegExp(r'^\d{2}\.\d{2}\.\d{2}\.\d{4}$').hasMatch(adm4)) {
      throw const WeatherException(WeatherErrorType.notFound, 'format adm4');
    }
    WeatherException? last;
    for (var attempt = 0; attempt <= _maxRetry; attempt++) {
      try {
        final res = await _dio.get<String>(
          '/prakiraan-cuaca',
          queryParameters: {'adm4': adm4},
        );
        final code = res.statusCode ?? 0;
        if (code == 200) {
          final body = res.data ?? '';
          if (body.trim().isEmpty) {
            throw const WeatherException(WeatherErrorType.empty);
          }
          return body;
        }
        if (code == 404 || code == 400) {
          throw WeatherException(WeatherErrorType.notFound, 'HTTP $code');
        }
        last = WeatherException(WeatherErrorType.server, 'HTTP $code');
      } on DioException catch (e) {
        switch (e.type) {
          case DioExceptionType.connectionTimeout:
          case DioExceptionType.sendTimeout:
          case DioExceptionType.receiveTimeout:
            last = const WeatherException(WeatherErrorType.timeout);
          case DioExceptionType.connectionError:
            last = const WeatherException(WeatherErrorType.offline);
          default:
            last = WeatherException(WeatherErrorType.unknown, e.message);
        }
      }
      if (attempt < _maxRetry) {
        await Future<void>.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
    throw last ?? const WeatherException(WeatherErrorType.unknown);
  }
}
