import 'dart:convert';
import 'dart:io';

import 'package:cuaca_desa/core/weather_exception.dart';
import 'package:cuaca_desa/data/api/bmkg_api.dart';
import 'package:cuaca_desa/data/model/weather_forecast.dart';
import 'package:cuaca_desa/data/repo/forecast_cache.dart';
import 'package:cuaca_desa/data/repo/weather_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeApi extends BmkgApi {
  FakeApi(this.handler);
  final Future<String> Function() handler;
  int calls = 0;

  @override
  Future<String> fetchForecastRaw(String adm4) {
    calls++;
    return handler();
  }
}

class MemCache implements ForecastCache {
  final Map<String, CachedBody> store = {};
  @override
  Future<CachedBody?> read(String adm4) async => store[adm4];
  @override
  Future<void> write(String adm4, String body, DateTime savedAt) async =>
      store[adm4] = CachedBody(body, savedAt);
}

void main() {
  final body =
      File('test/fixtures/bmkg_32.73.01.1001.json').readAsStringSync();
  const adm4 = '32.73.01.1001';

  group('parsing fixture', () {
    final f = WeatherForecast.fromJson(
      jsonDecode(body) as Map<String, dynamic>,
    );

    test('lokasi', () {
      expect(f.location.adm4, adm4);
      expect(f.location.desa, 'Sukarasa');
      expect(f.location.kotkab, 'Kota Bandung');
      expect(f.location.utcOffset, const Duration(hours: 7));
    });

    test('hari dan entri', () {
      expect(f.days.map((d) => d.length), [3, 8, 8]);
      expect(f.entries.length, 19);
      final e = f.entries.first;
      expect(e.temperature, 23);
      expect(e.weatherCode, 61);
      expect(e.description, 'Hujan Ringan');
      expect(e.humidity, 86);
      expect(e.visibility, isNull);
      expect(e.utcTime, DateTime.utc(2026, 12, 2, 9));
      expect(e.localTime, DateTime(2026, 12, 2, 16));
    });

    test('current dan upcoming', () {
      final now = DateTime.utc(2026, 12, 2, 13);
      expect(f.current(now).utcTime, DateTime.utc(2026, 12, 2, 12));
      final up = f.upcoming(hours: 24, now: now);
      expect(up.first.utcTime, DateTime.utc(2026, 12, 2, 12));
      expect(up.last.utcTime.isAfter(now.add(const Duration(hours: 24))),
          isFalse);
    });

    test('bentuk salah memicu FormatException', () {
      expect(() => WeatherForecast.fromJson({'data': []}),
          throwsFormatException);
    });
  });

  group('repository', () {
    late MemCache cache;
    var now = DateTime(2026, 12, 2, 10);
    setUp(() {
      cache = MemCache();
      now = DateTime(2026, 12, 2, 10);
    });

    WeatherRepository repo(FakeApi api) =>
        WeatherRepository(api: api, cache: cache, clock: () => now);

    test('ambil lalu simpan cache', () async {
      final api = FakeApi(() async => body);
      final f = await repo(api).getForecast(adm4);
      expect(f.fromCache, isFalse);
      expect(cache.store[adm4], isNotNull);
    });

    test('cache segar tidak memanggil API', () async {
      final api = FakeApi(() async => body);
      final r = repo(api);
      await r.getForecast(adm4);
      now = now.add(const Duration(minutes: 20));
      final f = await r.getForecast(adm4);
      expect(api.calls, 1);
      expect(f.fromCache, isTrue);
    });

    test('cache basi memanggil API lagi', () async {
      final api = FakeApi(() async => body);
      final r = repo(api);
      await r.getForecast(adm4);
      now = now.add(const Duration(minutes: 50));
      await r.getForecast(adm4);
      expect(api.calls, 2);
    });

    test('tanpa internet pakai cache basi', () async {
      var fail = false;
      final api = FakeApi(() async {
        if (fail) throw const WeatherException(WeatherErrorType.offline);
        return body;
      });
      final r = repo(api);
      await r.getForecast(adm4);
      now = now.add(const Duration(hours: 5));
      fail = true;
      final f = await r.getForecast(adm4);
      expect(f.fromCache, isTrue);
    });

    test('tanpa internet dan tanpa cache melempar offline', () async {
      final api = FakeApi(
          () async => throw const WeatherException(WeatherErrorType.offline));
      expect(
        repo(api).getForecast(adm4),
        throwsA(isA<WeatherException>()
            .having((e) => e.type, 'type', WeatherErrorType.offline)),
      );
    });

    test('respons kosong', () async {
      final api = FakeApi(() async => '{"lokasi":{},"data":[]}');
      expect(
        repo(api).getForecast(adm4),
        throwsA(isA<WeatherException>()
            .having((e) => e.type, 'type', WeatherErrorType.empty)),
      );
    });

    test('kode salah tidak jatuh ke cache', () async {
      final api = FakeApi(() async => '{"error":"Data cuaca tidak ditemukan"}');
      expect(
        repo(api).getForecast(adm4),
        throwsA(isA<WeatherException>()
            .having((e) => e.type, 'type', WeatherErrorType.notFound)),
      );
    });
  });

  test('format adm4 salah ditolak sebelum request', () {
    expect(
      BmkgApi().fetchForecastRaw('abc'),
      throwsA(isA<WeatherException>()
          .having((e) => e.type, 'type', WeatherErrorType.notFound)),
    );
  });
}
