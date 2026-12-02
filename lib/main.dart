import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'core/settings.dart';
import 'data/repo/favorites_store.dart';
import 'data/repo/forecast_cache.dart';
import 'features/home/home_page.dart';
import 'features/search/favorites_controller.dart';
import 'features/search/search_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Hive.initFlutter();
  final cache = await HiveForecastCache.open();
  final favorites = await HiveFavoritesStore.open();
  final settings = await HiveSettingsStore.open();
  runApp(
    ProviderScope(
      // Riverpod 3 mengulang provider gagal otomatis dan menahan state di
      // 'loading'. Pengulangan sudah ditangani repository, jadi matikan.
      retry: (_, _) => null,
      overrides: [
        forecastCacheProvider.overrideWithValue(cache),
        favoritesStoreProvider.overrideWithValue(favorites),
        settingsStoreProvider.overrideWithValue(settings),
      ],
      child: const CuacaDesaApp(),
    ),
  );
}

class CuacaDesaApp extends StatelessWidget {
  const CuacaDesaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cuaca Desa',
      debugShowCheckedModeBanner: false,
      // Halaman pengaturan dan dialog mengikuti tema sistem (STYLE.md 9).
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4FD1C5)),
        fontFamily: 'Inter',
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4FD1C5),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Inter',
      ),
      home: const _Root(),
    );
  }
}

/// Belum punya lokasi: layar pilih lokasi. Sudah punya: layar utama.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = ref.watch(favoritesProvider);
    return fav.favorites.isEmpty
        ? const SearchPage(firstRun: true)
        : const HomePage();
  }
}
