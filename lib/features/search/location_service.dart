import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/model/region.dart';
import '../../data/repo/region_repository.dart';

enum GpsFailure { serviceOff, denied, deniedForever, unavailable, noMatch }

class GpsException implements Exception {
  const GpsException(this.failure, {this.candidates = const []});

  final GpsFailure failure;

  /// Saran wilayah (mis. satu kecamatan) bila desa tak cocok persis.
  final List<Region> candidates;

  String get message {
    switch (failure) {
      case GpsFailure.serviceOff:
        return 'GPS mati. Aktifkan lokasi lalu coba lagi.';
      case GpsFailure.denied:
        return 'Izin lokasi ditolak.';
      case GpsFailure.deniedForever:
        return 'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan HP.';
      case GpsFailure.unavailable:
        return 'Lokasi tidak bisa ditentukan. Coba cari manual.';
      case GpsFailure.noMatch:
        return 'Desa tidak dikenali. Pilih dari saran atau cari manual.';
    }
  }
}

/// Mencari wilayah terdekat. Izin hanya "saat dipakai"; koordinat tidak
/// disimpan dan hanya diproses di perangkat (geocoder bawaan sistem).
class LocationService {
  Future<Region> findNearest(RegionIndex index) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const GpsException(GpsFailure.serviceOff);
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) {
      throw const GpsException(GpsFailure.denied);
    }
    if (perm == LocationPermission.deniedForever) {
      throw const GpsException(GpsFailure.deniedForever);
    }

    final pos = await _position();

    final List<Placemark> marks;
    try {
      marks = await Geocoding(locale: const Locale('id', 'ID'))
          .placemarkFromCoordinates(pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint('gps: $e');
      throw const GpsException(GpsFailure.unavailable);
    }

    Region? hit;
    String? district;
    String? city;
    for (final m in marks) {
      city ??= _first([m.subAdministrativeArea]);
      district ??= _first([m.locality]);
      for (final village in [m.subLocality, m.name, m.thoroughfare]) {
        if (village == null || village.isEmpty) continue;
        hit = index.match(
          village: village,
          district: m.locality,
          city: m.subAdministrativeArea,
        );
        if (hit != null) return hit;
      }
    }
    final suggestions = district == null
        ? const <Region>[]
        : index.inDistrict(district, city: city);
    throw GpsException(GpsFailure.noMatch, candidates: suggestions);
  }

  /// Posisi terkini: penyedia gabungan dulu, lalu LocationManager, lalu
  /// posisi terakhir yang diketahui.
  Future<Position> _position() async {
    final attempts = <LocationSettings>[
      const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 10),
      ),
      AndroidSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
        forceLocationManager: true,
      ),
    ];
    for (final s in attempts) {
      try {
        return await Geolocator.getCurrentPosition(locationSettings: s);
      } catch (e) {
        debugPrint('gps: $e');
      }
    }
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return last;
    throw const GpsException(GpsFailure.unavailable);
  }

  static String? _first(List<String?> v) {
    for (final s in v) {
      if (s != null && s.isNotEmpty) return s;
    }
    return null;
  }
}
