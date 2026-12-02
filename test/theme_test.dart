import 'dart:convert';
import 'dart:io';

import 'package:cuaca_desa/data/model/weather_forecast.dart';
import 'package:cuaca_desa/ui/weather_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  contrastMain();
  final f = WeatherForecast.fromJson(
    jsonDecode(File('test/fixtures/bmkg_32.73.01.1001.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('klasifikasi deskripsi BMKG dari fixture', () {
    final kinds = {for (final e in f.entries) e.description: kindOf(e)};
    expect(kinds['Hujan Ringan'], WeatherKind.rain);
    expect(kinds['Berawan'], WeatherKind.cloudy);
    expect(kinds['Cerah'], WeatherKind.clear);
    expect(kinds['Cerah Berawan'], isIn([WeatherKind.clear, WeatherKind.cloudy]));
  });

  test('fase hari', () {
    expect(phaseOf(6), DayPhase.morning);
    expect(phaseOf(12), DayPhase.noon);
    expect(phaseOf(16), DayPhase.evening);
    expect(phaseOf(22), DayPhase.night);
    expect(phaseOf(3), DayPhase.night);
  });

  test('semua kombinasi punya gradien', () {
    for (final k in WeatherKind.values) {
      for (final p in DayPhase.values) {
        expect(gradientFor(k, p).length, 2);
      }
    }
  });

  test('waktu setempat memakai offset lokasi', () {
    final now = DateTime.utc(2026, 12, 2, 13);
    expect(f.localNow(now), DateTime.utc(2026, 12, 2, 20));
  });
}

void contrastMain() {
  group('kontras', () {
    for (final k in WeatherKind.values) {
      for (final p in DayPhase.values) {
        test('$k/$p teks sekunder >= 4.5:1 dengan scrim', () {
          final a = scrimAlphaFor(k, p);
          // ignore: avoid_print
          print('scrim $k/$p = $a');
          const white = Color(0xFFFFFFFF);
          for (final s in gradientFor(k, p)) {
            final bg = over(const Color(0xFF000000), a, s);
            final card = cardOver(bg, light: isLightBackground(k, p));
            expect(contrastRatio(over(white, secondaryAlpha, bg), bg),
                greaterThanOrEqualTo(4.5));
            expect(contrastRatio(over(white, secondaryAlpha, card), card),
                greaterThanOrEqualTo(4.5));
          }
        });
      }
    }
  });
}
