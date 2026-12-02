import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../model/region.dart';

class FavoritesData {
  const FavoritesData({this.favorites = const [], this.primaryAdm4});

  final List<Region> favorites;
  final String? primaryAdm4;

  Region? get primary {
    if (favorites.isEmpty) return null;
    for (final r in favorites) {
      if (r.adm4 == primaryAdm4) return r;
    }
    return favorites.first;
  }
}

abstract class FavoritesStore {
  FavoritesData load();
  Future<void> save(FavoritesData data);
}

class HiveFavoritesStore implements FavoritesStore {
  HiveFavoritesStore(this._box);

  static const boxName = 'prefs';
  static const _kFavorites = 'favorites';
  static const _kPrimary = 'primary';
  final Box<String> _box;

  static Future<HiveFavoritesStore> open() async =>
      HiveFavoritesStore(await Hive.openBox<String>(boxName));

  @override
  FavoritesData load() {
    final raw = _box.get(_kFavorites);
    var list = <Region>[];
    if (raw != null) {
      try {
        list = [
          for (final e in jsonDecode(raw) as List)
            Region.fromJson(e as Map<String, dynamic>),
        ];
      } catch (_) {
        list = [];
      }
    }
    return FavoritesData(favorites: list, primaryAdm4: _box.get(_kPrimary));
  }

  @override
  Future<void> save(FavoritesData data) async {
    await _box.put(
      _kFavorites,
      jsonEncode([for (final r in data.favorites) r.toJson()]),
    );
    final p = data.primaryAdm4;
    if (p == null) {
      await _box.delete(_kPrimary);
    } else {
      await _box.put(_kPrimary, p);
    }
  }
}
