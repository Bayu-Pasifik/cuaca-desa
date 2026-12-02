import 'dart:io';

import 'package:cuaca_desa/data/model/region.dart';
import 'package:cuaca_desa/data/repo/favorites_store.dart';
import 'package:cuaca_desa/data/repo/region_repository.dart';
import 'package:cuaca_desa/features/search/favorites_controller.dart';
import 'package:cuaca_desa/core/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class MemStore implements FavoritesStore {
  FavoritesData data = const FavoritesData();
  @override
  FavoritesData load() => data;
  @override
  Future<void> save(FavoritesData d) async => data = d;
}

void main() {
  final index = RegionIndex.parse(
    File('assets/data/wilayah.tsv').readAsStringSync(),
  );

  test('data wilayah termuat lengkap', () {
    expect(index.length, greaterThan(80000));
    final r = index.byCode('32.73.01.1001')!;
    expect(r.name, 'Sukarasa');
    expect(r.kecamatan, 'Sukasari');
    expect(r.kabkota, 'Kota Bandung');
    expect(r.provinsi, 'Jawa Barat');
  });

  test('pencarian nama', () {
    final res = index.search('sukarasa');
    expect(res.any((r) => r.adm4 == '32.73.01.1001'), isTrue);
    expect(res.first.name.toLowerCase(), startsWith('sukarasa'));
  });

  test('pencarian dengan konteks wilayah', () {
    final res = index.search('sukarasa bandung');
    expect(res.first.adm4, '32.73.01.1001');
  });

  test('pencarian terlalu pendek kosong', () {
    expect(index.search('a'), isEmpty);
    expect(index.search(''), isEmpty);
  });

  test('match geocoder', () {
    final r = index.match(
      village: 'Sukarasa',
      district: 'Kecamatan Sukasari',
      city: 'Kota Bandung',
    );
    expect(r?.adm4, '32.73.01.1001');
    expect(index.match(village: 'Tidak Ada Desa Ini'), isNull);
  });

  group('favorit', () {
    late ProviderContainer c;
    late MemStore store;
    setUp(() {
      store = MemStore();
      c = ProviderContainer(
        overrides: [favoritesStoreProvider.overrideWithValue(store)],
      );
    });
    tearDown(() => c.dispose());

    Region fake(int i) => Region(
          adm4: '11.01.01.100$i',
          name: 'D$i',
          kecamatan: 'K',
          kabkota: 'B',
          provinsi: 'P',
        );

    test('tambah, utama otomatis, batas 5', () async {
      final ctrl = c.read(favoritesProvider.notifier);
      for (var i = 1; i <= 5; i++) {
        expect(await ctrl.add(fake(i)), AddResult.added);
      }
      expect(await ctrl.add(fake(6)), AddResult.full);
      expect(await ctrl.add(fake(1)), AddResult.alreadyExists);
      expect(c.read(favoritesProvider).primary, fake(1));
      expect(store.data.favorites.length, 5);
    });

    test('hapus utama memindahkan utama', () async {
      final ctrl = c.read(favoritesProvider.notifier);
      await ctrl.add(fake(1));
      await ctrl.add(fake(2));
      await ctrl.remove(fake(1));
      expect(c.read(favoritesProvider).primary, fake(2));
    });
  });
}
