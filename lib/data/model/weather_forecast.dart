/// Model prakiraan BMKG. Bentuk mengikuti respons asli
/// (lihat test/fixtures/bmkg_32.73.01.1001.json).
class WeatherLocation {
  const WeatherLocation({
    required this.adm4,
    required this.desa,
    required this.kecamatan,
    required this.kotkab,
    required this.provinsi,
    required this.lat,
    required this.lon,
    required this.timezone,
  });

  factory WeatherLocation.fromJson(Map<String, dynamic> json) {
    return WeatherLocation(
      adm4: json['adm4'] as String? ?? '',
      desa: json['desa'] as String? ?? '',
      kecamatan: json['kecamatan'] as String? ?? '',
      kotkab: json['kotkab'] as String? ?? '',
      provinsi: json['provinsi'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lon: (json['lon'] as num?)?.toDouble() ?? 0,
      timezone: json['timezone'] as String? ?? '+0700',
    );
  }

  final String adm4;
  final String desa;
  final String kecamatan;
  final String kotkab;
  final String provinsi;
  final double lat;
  final double lon;

  /// Offset seperti "+0700" (dari `data[].lokasi.timezone`) atau nama zona.
  final String timezone;

  Duration get utcOffset {
    final match = RegExp(r'^([+-])(\d{2})(\d{2})$').firstMatch(timezone);
    if (match != null) {
      final sign = match.group(1) == '-' ? -1 : 1;
      final h = int.parse(match.group(2)!);
      final m = int.parse(match.group(3)!);
      return Duration(minutes: sign * (h * 60 + m));
    }
    switch (timezone) {
      case 'Asia/Makassar':
        return const Duration(hours: 8);
      case 'Asia/Jayapura':
        return const Duration(hours: 9);
      default:
        return const Duration(hours: 7);
    }
  }
}

class ForecastEntry {
  const ForecastEntry({
    required this.utcTime,
    required this.localTime,
    required this.temperature,
    required this.cloudCover,
    required this.precipitation,
    required this.weatherCode,
    required this.description,
    required this.windDegrees,
    required this.windFrom,
    required this.windSpeed,
    required this.humidity,
    required this.visibility,
    required this.visibilityText,
    required this.iconUrl,
  });

  factory ForecastEntry.fromJson(Map<String, dynamic> json) {
    final utcRaw = '${json['utc_datetime']}'.replaceFirst(' ', 'T');
    final utc = DateTime.parse('${utcRaw}Z');
    final localRaw = json['local_datetime'] as String?;
    return ForecastEntry(
      utcTime: utc,
      localTime: localRaw == null
          ? utc
          : DateTime.parse(localRaw.replaceFirst(' ', 'T')),
      temperature: (json['t'] as num?)?.toDouble() ?? 0,
      cloudCover: (json['tcc'] as num?)?.toInt() ?? 0,
      precipitation: (json['tp'] as num?)?.toDouble() ?? 0,
      weatherCode: (json['weather'] as num?)?.toInt() ?? 0,
      description: json['weather_desc'] as String? ?? '',
      windDegrees: (json['wd_deg'] as num?)?.toInt() ?? 0,
      windFrom: json['wd'] as String? ?? '',
      windSpeed: (json['ws'] as num?)?.toDouble() ?? 0,
      humidity: (json['hu'] as num?)?.toInt() ?? 0,
      visibility: _toDouble(json['vs']),
      visibilityText: json['vs_text'] as String?,
      iconUrl: json['image'] as String?,
    );
  }

  static double? _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  /// Waktu UTC (dipakai untuk perbandingan).
  final DateTime utcTime;

  /// Waktu setempat (jam dinding), untuk tampilan.
  final DateTime localTime;

  /// Suhu °C (`t`).
  final double temperature;

  /// Tutupan awan % (`tcc`).
  final int cloudCover;

  /// Curah hujan mm (`tp`).
  final double precipitation;

  /// Kode cuaca BMKG (`weather`).
  final int weatherCode;
  final String description;
  final int windDegrees;
  final String windFrom;

  /// Kecepatan angin (`ws`).
  final double windSpeed;

  /// Kelembapan % (`hu`).
  final int humidity;

  /// Jarak pandang (`vs`); bisa null.
  final double? visibility;
  final String? visibilityText;
  final String? iconUrl;
}

class WeatherForecast {
  const WeatherForecast({
    required this.location,
    required this.days,
    required this.fetchedAt,
    this.fromCache = false,
    this.offline = false,
  });

  /// Parse badan respons BMKG. Lempar [FormatException] bila bentuknya salah.
  factory WeatherForecast.fromJson(
    Map<String, dynamic> json, {
    DateTime? fetchedAt,
    bool fromCache = false,
  }) {
    final dataList = json['data'];
    if (dataList is! List || dataList.isEmpty) {
      throw const FormatException('data kosong');
    }
    final first = dataList.first as Map<String, dynamic>;
    final outer = json['lokasi'] as Map<String, dynamic>? ?? const {};
    final inner = first['lokasi'] as Map<String, dynamic>? ?? const {};
    final loc = WeatherLocation.fromJson({
      ...outer,
      ...inner,
      // Yang dalam berupa offset ("+0700"), yang luar nama zona.
      'timezone': inner['timezone'] ?? outer['timezone'],
    });
    final cuaca = first['cuaca'];
    if (cuaca is! List) throw const FormatException('cuaca tidak ada');
    final days = <List<ForecastEntry>>[
      for (final day in cuaca)
        [
          for (final e in day as List)
            ForecastEntry.fromJson(e as Map<String, dynamic>),
        ],
    ].where((d) => d.isNotEmpty).toList();
    if (days.isEmpty) throw const FormatException('prakiraan kosong');
    return WeatherForecast(
      location: loc,
      days: days,
      fetchedAt: fetchedAt ?? DateTime.now(),
      fromCache: fromCache,
    );
  }

  final WeatherLocation location;

  /// Entri dikelompokkan per hari (urutan waktu naik).
  final List<List<ForecastEntry>> days;
  final DateTime fetchedAt;
  final bool fromCache;

  /// Pembaruan gagal karena jaringan; yang tampil adalah cache lama.
  final bool offline;

  WeatherForecast copyWith({bool? offline}) => WeatherForecast(
        location: location,
        days: days,
        fetchedAt: fetchedAt,
        fromCache: fromCache,
        offline: offline ?? this.offline,
      );

  /// Waktu setempat sekarang di lokasi ini (jam dinding).
  DateTime localNow([DateTime? now]) =>
      (now ?? DateTime.now()).toUtc().add(location.utcOffset);

  List<ForecastEntry> get entries => [for (final d in days) ...d];

  /// Entri yang sedang berlaku: terakhir yang mulai <= [now]; jika semua
  /// di masa depan, entri pertama. Prakiraan 3 jam, jadi entri berlaku
  /// sampai 3 jam setelah mulai.
  ForecastEntry current([DateTime? now]) {
    final t = (now ?? DateTime.now()).toUtc();
    var pick = entries.first;
    for (final e in entries) {
      if (!e.utcTime.isAfter(t)) pick = e;
    }
    return pick;
  }

  /// Entri dari yang sedang berlaku sampai [hours] jam ke depan.
  List<ForecastEntry> upcoming({int hours = 24, DateTime? now}) {
    final t = (now ?? DateTime.now()).toUtc();
    final start = current(t).utcTime;
    final end = t.add(Duration(hours: hours));
    return [
      for (final e in entries)
        if (!e.utcTime.isBefore(start) && !e.utcTime.isAfter(end)) e,
    ];
  }
}
