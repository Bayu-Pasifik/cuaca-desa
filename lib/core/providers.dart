import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/bmkg_api.dart';
import '../data/repo/favorites_store.dart';
import '../data/repo/forecast_cache.dart';
import '../data/repo/region_repository.dart';
import '../data/repo/weather_repository.dart';

/// Di-override di `main()` setelah Hive terbuka.
final forecastCacheProvider = Provider<ForecastCache>(
  (ref) => throw UnimplementedError('forecastCacheProvider belum di-override'),
);

final favoritesStoreProvider = Provider<FavoritesStore>(
  (ref) => throw UnimplementedError('favoritesStoreProvider belum di-override'),
);

final bmkgApiProvider = Provider<BmkgApi>((ref) => BmkgApi());

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(
    api: ref.watch(bmkgApiProvider),
    cache: ref.watch(forecastCacheProvider),
  ),
);

/// Indeks wilayah, dimuat sekali dari asset.
final regionIndexProvider = FutureProvider<RegionIndex>(
  (ref) => RegionIndex.load(),
);
