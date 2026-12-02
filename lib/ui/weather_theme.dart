import 'package:material_ui/material_ui.dart';

import '../data/model/weather_forecast.dart';

enum WeatherKind { clear, cloudy, rain, thunder, fog }

enum DayPhase { morning, noon, evening, night }

/// Petakan deskripsi BMKG (teks, bukan kode) ke jenis latar. Kode cuaca
/// BMKG tidak dipakai karena pemetaannya tidak bisa ditebak dari ingatan;
/// deskripsi pada respons nyata sudah jelas.
WeatherKind kindOf(ForecastEntry e) {
  final d = e.description.toLowerCase();
  if (d.contains('petir')) return WeatherKind.thunder;
  if (d.contains('hujan')) return WeatherKind.rain;
  if (d.contains('kabut') || d.contains('asap') || d.contains('kabur')) {
    return WeatherKind.fog;
  }
  if (d.contains('cerah berawan')) {
    return e.cloudCover >= 60 ? WeatherKind.cloudy : WeatherKind.clear;
  }
  if (d.contains('berawan')) return WeatherKind.cloudy;
  if (d.contains('cerah')) return WeatherKind.clear;
  return e.cloudCover >= 70 ? WeatherKind.cloudy : WeatherKind.clear;
}

DayPhase phaseOf(int hour) {
  if (hour >= 5 && hour < 10) return DayPhase.morning;
  if (hour >= 10 && hour < 15) return DayPhase.noon;
  if (hour >= 15 && hour < 18) return DayPhase.evening;
  return DayPhase.night;
}

const _gradients = <WeatherKind, Map<DayPhase, List<int>>>{
  WeatherKind.clear: {
    DayPhase.morning: [0xFFFFD9A0, 0xFF8EC9F0],
    DayPhase.noon: [0xFF4FA8E8, 0xFFB8E0FA],
    DayPhase.evening: [0xFFFF9A5A, 0xFF6A5ACD],
    DayPhase.night: [0xFF0B1D3A, 0xFF2B3F73],
  },
  WeatherKind.cloudy: {
    DayPhase.morning: [0xFFD7DEE8, 0xFF9FB4CC],
    DayPhase.noon: [0xFF8FA6BF, 0xFFC9D6E4],
    DayPhase.evening: [0xFFB07C8C, 0xFF5E5E8A],
    DayPhase.night: [0xFF1A2338, 0xFF394862],
  },
  WeatherKind.rain: {
    DayPhase.morning: [0xFF7C8EA3, 0xFF4C5D72],
    DayPhase.noon: [0xFF5C6F86, 0xFF3A4A5E],
    DayPhase.evening: [0xFF5A5870, 0xFF2E3045],
    DayPhase.night: [0xFF10192B, 0xFF26324A],
  },
  WeatherKind.thunder: {
    DayPhase.morning: [0xFF4A5568, 0xFF1F2937],
    DayPhase.noon: [0xFF3B4558, 0xFF1A2230],
    DayPhase.evening: [0xFF3A3350, 0xFF17141F],
    DayPhase.night: [0xFF0A0F1C, 0xFF1A2236],
  },
  WeatherKind.fog: {
    DayPhase.morning: [0xFFD9DDE2, 0xFFA9B1BB],
    DayPhase.noon: [0xFFC7CDD4, 0xFF9AA3AE],
    DayPhase.evening: [0xFFB9A8AE, 0xFF7D7787],
    DayPhase.night: [0xFF2A3140, 0xFF4A5364],
  },
};

/// Gradien latar (atas ke bawah) sesuai STYLE.md.
List<Color> gradientFor(WeatherKind kind, DayPhase phase) =>
    [for (final c in _gradients[kind]![phase]!) Color(c)];

/// Latar terang perlu lapisan gelap tipis agar teks putih tetap terbaca.
bool isLightBackground(WeatherKind kind, DayPhase phase) {
  if (phase != DayPhase.morning && phase != DayPhase.noon) return false;
  return kind == WeatherKind.clear ||
      kind == WeatherKind.cloudy ||
      kind == WeatherKind.fog;
}

IconData iconFor(ForecastEntry e, {required bool night}) {
  final d = e.description.toLowerCase();
  switch (kindOf(e)) {
    case WeatherKind.thunder:
      return Icons.thunderstorm;
    case WeatherKind.rain:
      return Icons.water_drop;
    case WeatherKind.fog:
      return Icons.foggy;
    case WeatherKind.cloudy:
      return Icons.cloud;
    case WeatherKind.clear:
      if (d.contains('berawan')) {
        return night ? Icons.nights_stay : Icons.wb_cloudy;
      }
      return night ? Icons.nightlight_round : Icons.wb_sunny;
  }
}

/// Semantik ikon untuk pembaca layar.
String semanticLabel(ForecastEntry e) => e.description;
