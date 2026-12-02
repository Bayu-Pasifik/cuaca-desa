import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/model/region.dart';
import '../../data/repo/favorites_store.dart';

const int maxFavorites = 5;

enum AddResult { added, alreadyExists, full }

class FavoritesController extends Notifier<FavoritesData> {
  @override
  FavoritesData build() => ref.watch(favoritesStoreProvider).load();

  Future<void> _set(FavoritesData next) async {
    state = next;
    await ref.read(favoritesStoreProvider).save(next);
  }

  /// Tambah lokasi. Lokasi pertama otomatis jadi utama.
  Future<AddResult> add(Region region) async {
    if (state.favorites.contains(region)) return AddResult.alreadyExists;
    if (state.favorites.length >= maxFavorites) return AddResult.full;
    final list = [...state.favorites, region];
    await _set(FavoritesData(
      favorites: list,
      primaryAdm4: state.primaryAdm4 ?? region.adm4,
    ));
    return AddResult.added;
  }

  Future<void> remove(Region region) async {
    final list = [...state.favorites]..remove(region);
    var primary = state.primaryAdm4;
    if (primary == region.adm4) primary = list.isEmpty ? null : list.first.adm4;
    await _set(FavoritesData(favorites: list, primaryAdm4: primary));
  }

  Future<void> setPrimary(Region region) async {
    if (!state.favorites.contains(region)) return;
    await _set(FavoritesData(
      favorites: state.favorites,
      primaryAdm4: region.adm4,
    ));
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesController, FavoritesData>(FavoritesController.new);
