import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/providers.dart';
import 'data/model/weather_forecast.dart';
import 'data/repo/forecast_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cache = await HiveForecastCache.open();
  runApp(
    ProviderScope(
      overrides: [forecastCacheProvider.overrideWithValue(cache)],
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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4FD1C5)),
        fontFamily: 'Inter',
      ),
      home: const _DataCheckPage(),
    );
  }
}

// Sementara: halaman cek data (diganti layar utama di Fase 3).
final _checkProvider = FutureProvider.family<WeatherForecast, String>(
  (ref, adm4) => ref.watch(weatherRepositoryProvider).getForecast(adm4),
);

class _DataCheckPage extends ConsumerWidget {
  const _DataCheckPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const adm4 = '32.73.01.1001';
    final state = ref.watch(_checkProvider(adm4));
    return Scaffold(
      appBar: AppBar(title: const Text('Cuaca Desa')),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (f) {
          final c = f.current();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${f.location.desa}, ${f.location.kecamatan}',
                  style: const TextStyle(fontSize: 22)),
              Text(f.location.kotkab),
              const SizedBox(height: 8),
              Text('${c.temperature.round()}° ${c.description}',
                  style: const TextStyle(fontSize: 32)),
              Text(f.fromCache ? 'dari cache' : 'dari jaringan'),
              const Divider(),
              for (final e in f.entries)
                Text('${e.localTime}  ${e.temperature.round()}°  ${e.description}'),
            ],
          );
        },
      ),
    );
  }
}
