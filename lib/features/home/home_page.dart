import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../data/model/region.dart';
import '../../data/model/weather_forecast.dart';
import '../../data/repo/favorites_store.dart';
import '../search/favorites_controller.dart';
import '../search/search_page.dart';

final forecastProvider = FutureProvider.family<WeatherForecast, String>(
  (ref, adm4) => ref.watch(weatherRepositoryProvider).getForecast(adm4),
);

/// Sementara: ringkasan + daftar lokasi. Diganti layar utama penuh di Fase 3.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = ref.watch(favoritesProvider);
    final primary = fav.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuaca Desa'),
        actions: [
          IconButton(
            tooltip: 'Tambah lokasi',
            icon: const Icon(Icons.add_location_alt_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchPage()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (primary != null) _Summary(region: primary),
          const SizedBox(height: 16),
          Text('Lokasi tersimpan (${fav.favorites.length}/$maxFavorites)',
              style: Theme.of(context).textTheme.titleMedium),
          for (final r in fav.favorites) _FavoriteTile(region: r, data: fav),
        ],
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(forecastProvider(region.adm4));
    return state.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('$e'),
      data: (f) {
        final c = f.current();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(region.name, style: const TextStyle(fontSize: 24)),
            Text(region.subtitle),
            const SizedBox(height: 8),
            Text('${c.temperature.round()}° ${c.description}',
                style: const TextStyle(fontSize: 32)),
          ],
        );
      },
    );
  }
}

class _FavoriteTile extends ConsumerWidget {
  const _FavoriteTile({required this.region, required this.data});

  final Region region;
  final FavoritesData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPrimary = data.primary == region;
    final ctrl = ref.read(favoritesProvider.notifier);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(isPrimary ? Icons.star : Icons.star_border),
      title: Text(region.name),
      subtitle: Text(region.subtitle),
      onTap: () => ctrl.setPrimary(region),
      trailing: IconButton(
        tooltip: 'Hapus ${region.name}',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => ctrl.remove(region),
      ),
    );
  }
}
