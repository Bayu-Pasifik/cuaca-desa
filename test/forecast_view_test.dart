import 'dart:io';

import 'package:cuaca_desa/core/providers.dart';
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

void main() {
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
    await tester.pumpAndSettle();
    expect(find.text('Sukarasa'), findsOneWidget);
    expect(find.text('PRAKIRAAN 3 HARI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sumber data: BMKG'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sumber data: BMKG'), findsOneWidget);
  });
}
