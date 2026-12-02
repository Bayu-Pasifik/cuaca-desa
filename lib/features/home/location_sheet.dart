import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../search/favorites_controller.dart';

/// Daftar lokasi tersimpan: pilih, jadikan utama, hapus, atau tambah.
class LocationSheet extends ConsumerWidget {
  const LocationSheet({super.key, required this.onAdd, required this.onSelect});

  final VoidCallback onAdd;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(favoritesProvider);
    final ctrl = ref.read(favoritesProvider.notifier);
    final canAdd = data.favorites.length < maxFavorites;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Lokasi (${data.favorites.length}/$maxFavorites)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          for (var i = 0; i < data.favorites.length; i++)
            ListTile(
              leading: IconButton(
                tooltip: data.primary == data.favorites[i]
                    ? 'Lokasi utama'
                    : 'Jadikan lokasi utama',
                icon: Icon(
                  data.primary == data.favorites[i]
                      ? Icons.star
                      : Icons.star_border,
                ),
                onPressed: () => ctrl.setPrimary(data.favorites[i]),
              ),
              title: Text(data.favorites[i].name),
              subtitle: Text(data.favorites[i].subtitle),
              onTap: () => onSelect(i),
              trailing: data.favorites.length > 1
                  ? IconButton(
                      tooltip: 'Hapus ${data.favorites[i].name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => ctrl.remove(data.favorites[i]),
                    )
                  : null,
            ),
          ListTile(
            leading: const Icon(Icons.add_location_alt_outlined),
            title: Text(
              canAdd ? 'Tambah lokasi' : 'Maksimal $maxFavorites lokasi',
            ),
            enabled: canAdd,
            onTap: canAdd ? onAdd : null,
          ),
        ],
      ),
    );
  }
}
