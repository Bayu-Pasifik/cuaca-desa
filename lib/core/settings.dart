import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class AppSettings {
  const AppSettings({this.powerSave = false});

  /// Mode hemat daya: latar statis, tanpa partikel.
  final bool powerSave;

  AppSettings copyWith({bool? powerSave}) =>
      AppSettings(powerSave: powerSave ?? this.powerSave);
}

abstract class SettingsStore {
  AppSettings load();
  Future<void> save(AppSettings settings);
}

class HiveSettingsStore implements SettingsStore {
  HiveSettingsStore(this._box);

  static const boxName = 'settings';
  static const _kPowerSave = 'powerSave';
  final Box<String> _box;

  static Future<HiveSettingsStore> open() async =>
      HiveSettingsStore(await Hive.openBox<String>(boxName));

  @override
  AppSettings load() =>
      AppSettings(powerSave: _box.get(_kPowerSave) == 'true');

  @override
  Future<void> save(AppSettings s) async {
    await _box.put(_kPowerSave, s.powerSave.toString());
  }
}

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError('settingsStoreProvider belum di-override'),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsStoreProvider).load();

  Future<void> setPowerSave(bool value) async {
    state = state.copyWith(powerSave: value);
    await ref.read(settingsStoreProvider).save(state);
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
