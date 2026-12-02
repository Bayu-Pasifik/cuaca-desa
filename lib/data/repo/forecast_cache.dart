import 'package:hive_flutter/hive_flutter.dart';

class CachedBody {
  const CachedBody(this.body, this.savedAt);
  final String body;
  final DateTime savedAt;
}

/// Cache respons mentah per kode adm4.
abstract class ForecastCache {
  Future<CachedBody?> read(String adm4);
  Future<void> write(String adm4, String body, DateTime savedAt);
}

class HiveForecastCache implements ForecastCache {
  HiveForecastCache(this._box);

  static const boxName = 'forecast_cache';
  final Box<String> _box;

  static Future<HiveForecastCache> open() async {
    final box = await Hive.openBox<String>(boxName);
    return HiveForecastCache(box);
  }

  @override
  Future<CachedBody?> read(String adm4) async {
    final body = _box.get(adm4);
    final ms = int.tryParse(_box.get('$adm4#ts') ?? '');
    if (body == null || ms == null) return null;
    return CachedBody(body, DateTime.fromMillisecondsSinceEpoch(ms));
  }

  @override
  Future<void> write(String adm4, String body, DateTime savedAt) async {
    await _box.put(adm4, body);
    await _box.put('$adm4#ts', savedAt.millisecondsSinceEpoch.toString());
  }
}
