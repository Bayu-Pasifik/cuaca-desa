import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../model/region.dart';

/// Indeks wilayah (nama ke kode adm4) dari berkas lokal
/// `assets/data/wilayah.tsv` (sumber: cahyadsn/wilayah, MIT).
class RegionIndex {
  RegionIndex._(this._regions, this._keys);

  /// Bangun dari isi TSV "kode, tab, nama" (semua tingkat dalam satu berkas).
  factory RegionIndex.parse(String tsv) {
    final names = <String, String>{};
    final villages = <MapEntry<String, String>>[];
    for (final line in tsv.split('\n')) {
      final tab = line.indexOf('\t');
      if (tab < 0) continue;
      final code = line.substring(0, tab);
      final name = line.substring(tab + 1).trim();
      if (code.length == 13) {
        villages.add(MapEntry(code, name));
      } else {
        names[code] = name;
      }
    }
    final regions = <Region>[];
    final keys = <String>[];
    for (final v in villages) {
      final code = v.key;
      final kec = names[code.substring(0, 8)];
      final kab = names[code.substring(0, 5)];
      final prov = names[code.substring(0, 2)];
      if (kec == null || kab == null || prov == null) continue;
      regions.add(Region(
        adm4: code,
        name: v.value,
        kecamatan: kec,
        kabkota: kab,
        provinsi: prov,
      ));
      keys.add(v.value.toLowerCase());
    }
    return RegionIndex._(regions, keys);
  }

  final List<Region> _regions;
  final List<String> _keys;

  int get length => _regions.length;

  /// Muat dari asset dan parse di isolate terpisah.
  static Future<RegionIndex> load([AssetBundle? bundle]) async {
    final text =
        await (bundle ?? rootBundle).loadString('assets/data/wilayah.tsv');
    return compute(_parseInIsolate, text);
  }

  static RegionIndex _parseInIsolate(String text) => RegionIndex.parse(text);

  Region? byCode(String adm4) {
    for (final r in _regions) {
      if (r.adm4 == adm4) return r;
    }
    return null;
  }

  /// Cari desa/kelurahan. Setiap kata harus muncul di nama desa,
  /// kecamatan, kabupaten/kota, atau provinsi. Nama desa yang diawali
  /// kata pertama diurutkan lebih dulu.
  List<Region> search(String query, {int limit = 50}) {
    final tokens = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty || tokens.join().length < 2) return const [];

    final scored = <(int, Region)>[];
    for (var i = 0; i < _regions.length; i++) {
      final r = _regions[i];
      final name = _keys[i];
      var ok = true;
      var score = 3;
      for (var t = 0; t < tokens.length; t++) {
        final token = tokens[t];
        if (name.contains(token)) {
          if (t == 0) score = name.startsWith(token) ? 0 : 1;
          continue;
        }
        final rest =
            '${r.kecamatan} ${r.kabkota} ${r.provinsi}'.toLowerCase();
        if (rest.contains(token)) {
          if (t == 0) score = 2;
          continue;
        }
        ok = false;
        break;
      }
      if (ok) scored.add((score, r));
    }
    scored.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      if (c != 0) return c;
      return a.$2.name.compareTo(b.$2.name);
    });
    return [for (final s in scored.take(limit)) s.$2];
  }

  /// Cocokkan nama dari geocoder (desa/kelurahan, kecamatan, kota) ke
  /// wilayah. Mengembalikan kandidat terbaik atau null.
  Region? match({String? village, String? district, String? city}) {
    String norm(String? s) => (s ?? '')
        .toLowerCase()
        .replaceAll(RegExp(r'\b(kecamatan|kec\.?|kabupaten|kab\.?|kota|kelurahan|kel\.?|desa)\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final v = norm(village);
    final d = norm(district);
    final c = norm(city);
    if (v.isEmpty) return null;
    Region? best;
    var bestScore = 0;
    for (var i = 0; i < _regions.length; i++) {
      if (_keys[i] != v) continue;
      final r = _regions[i];
      var score = 1;
      if (d.isNotEmpty && norm(r.kecamatan) == d) score += 2;
      if (c.isNotEmpty && norm(r.kabkota) == c) score += 2;
      if (score > bestScore) {
        best = r;
        bestScore = score;
      }
    }
    // Nama saja (skor 1) terlalu ambigu bila ada konteks yang tidak cocok.
    if (best != null && bestScore == 1 && (d.isNotEmpty || c.isNotEmpty)) {
      return null;
    }
    return best;
  }

  /// Kecamatan yang namanya cocok dengan [district] (+ kota bila ada);
  /// dipakai sebagai cadangan saat desa tak dikenali.
  List<Region> inDistrict(String district, {String? city, int limit = 50}) {
    final d = district.toLowerCase();
    final c = (city ?? '').toLowerCase();
    final out = <Region>[];
    for (final r in _regions) {
      if (!r.kecamatan.toLowerCase().contains(d)) continue;
      if (c.isNotEmpty && !r.kabkota.toLowerCase().contains(c)) continue;
      out.add(r);
      if (out.length >= limit) break;
    }
    return out;
  }
}
