/// Satu desa/kelurahan (tingkat adm4) beserta induknya.
class Region {
  const Region({
    required this.adm4,
    required this.name,
    required this.kecamatan,
    required this.kabkota,
    required this.provinsi,
  });

  factory Region.fromJson(Map<String, dynamic> json) => Region(
        adm4: json['adm4'] as String,
        name: json['name'] as String,
        kecamatan: json['kecamatan'] as String,
        kabkota: json['kabkota'] as String,
        provinsi: json['provinsi'] as String,
      );

  final String adm4;
  final String name;
  final String kecamatan;
  final String kabkota;
  final String provinsi;

  /// Baris kedua pada daftar: kecamatan, kabupaten/kota.
  String get subtitle => '$kecamatan, $kabkota';

  /// Teks lengkap untuk pencarian/label.
  String get fullLabel => '$name, $kecamatan, $kabkota, $provinsi';

  Map<String, dynamic> toJson() => {
        'adm4': adm4,
        'name': name,
        'kecamatan': kecamatan,
        'kabkota': kabkota,
        'provinsi': provinsi,
      };

  @override
  bool operator ==(Object other) => other is Region && other.adm4 == adm4;

  @override
  int get hashCode => adm4.hashCode;
}
