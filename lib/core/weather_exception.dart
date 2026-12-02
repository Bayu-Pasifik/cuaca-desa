enum WeatherErrorType { timeout, offline, empty, notFound, server, unknown }

class WeatherException implements Exception {
  const WeatherException(this.type, [this.detail]);

  final WeatherErrorType type;
  final String? detail;

  String get message {
    switch (type) {
      case WeatherErrorType.timeout:
        return 'Koneksi terlalu lama. Coba lagi sebentar.';
      case WeatherErrorType.offline:
        return 'Tidak ada koneksi internet.';
      case WeatherErrorType.empty:
        return 'Data cuaca kosong untuk wilayah ini.';
      case WeatherErrorType.notFound:
        return 'Kode wilayah tidak ditemukan.';
      case WeatherErrorType.server:
        return 'Server BMKG sedang bermasalah.';
      case WeatherErrorType.unknown:
        return 'Terjadi kesalahan tak terduga.';
    }
  }

  @override
  String toString() =>
      'WeatherException($type${detail != null ? ', $detail' : ''})';
}
