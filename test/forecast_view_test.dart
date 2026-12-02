import 'dart:io';

import 'package:cuaca_desa/core/providers.dart';
import 'package:cuaca_desa/core/settings.dart';
import 'package:cuaca_desa/ui/background/scene_painter.dart';
import 'package:cuaca_desa/ui/background/weather_background.dart';
import 'package:cuaca_desa/ui/weather_theme.dart';
import 'package:cuaca_desa/data/api/bmkg_api.dart';
import 'package:cuaca_desa/data/model/region.dart';
import 'package:cuaca_desa/data/repo/forecast_cache.dart';
import 'package:cuaca_desa/features/home/forecast_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

class _Api extends BmkgApi {
  @override
  Future<String> fetchForecastRaw(String adm4) async =>
      File('test/fixtures/bmkg_32.73.01.1001.json').readAsStringSync();
}

class _Cache implements ForecastCache {
  @override
  Future<CachedBody?> read(String adm4) async => null;
  @override
  Future<void> write(String adm4, String body, DateTime savedAt) async {}
}

class _Settings implements SettingsStore {
  _Settings(this.value);
  AppSettings value;
  @override
  AppSettings load() => value;
  @override
  Future<void> save(AppSettings s) async => value = s;
}

void main() {
  largeTextMain();
  testWidgets('ForecastView menampilkan data', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bmkgApiProvider.overrideWithValue(_Api()),
          forecastCacheProvider.overrideWithValue(_Cache()),
          settingsStoreProvider
              .overrideWithValue(_Settings(const AppSettings(powerSave: true))),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ForecastView(
              region: Region(
                adm4: '32.73.01.1001',
                name: 'Sukarasa',
                kecamatan: 'Sukasari',
                kabkota: 'Kota Bandung',
                provinsi: 'Jawa Barat',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Animasi hitung: belum mencapai nilai akhir di awal.
    final hero = find.byWidgetPredicate(
      (w) => w is Text && w.style?.fontSize == 96 && w.data == '23°',
    );
    expect(hero, findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(hero, findsOneWidget);
    expect(find.text('Sukarasa'), findsOneWidget);
    expect(find.text('PRAKIRAAN 3 HARI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sumber data: BMKG'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sumber data: BMKG'), findsOneWidget);
  });

  testWidgets('semua kondisi dan fase tergambar tanpa error', (tester) async {
    for (final kind in WeatherKind.values) {
      for (final phase in DayPhase.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: SizedBox(
              width: 400,
              height: 800,
              child: WeatherBackground(
                powerSave: false,
                spec: SceneSpec(
                  kind: kind,
                  phase: phase,
                  cloudCover: 80,
                  precipitation: 3,
                  hour: 13.5,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        // Beberapa detik gerak, termasuk jendela kilatan petir.
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 700));
        }
        expect(tester.takeException(), isNull, reason: '${kind.name}/${phase.name}');
      }
    }
  });

  testWidgets('mode hemat daya tidak memasang adegan animasi', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WeatherBackground(
          powerSave: true,
          spec: SceneSpec(
            kind: WeatherKind.rain,
            phase: DayPhase.night,
            cloudCover: 90,
            precipitation: 5,
            hour: 22,
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(RepaintBoundary), findsWidgets);
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((c) => c.painter is ScenePainter);
    expect(painters, isEmpty);
  });
}

void largeTextMain() {
  testWidgets('teks 2.0x tanpa overflow', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bmkgApiProvider.overrideWithValue(_Api()),
          forecastCacheProvider.overrideWithValue(_Cache()),
          settingsStoreProvider
              .overrideWithValue(_Settings(const AppSettings(powerSave: true))),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: const Scaffold(
            body: ForecastView(
              region: Region(
                adm4: '32.73.01.1001',
                name: 'Sukarasa',
                kecamatan: 'Sukasari',
                kabkota: 'Kota Bandung',
                provinsi: 'Jawa Barat',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Sukarasa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
