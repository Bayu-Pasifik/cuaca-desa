# TASK — Rencana Pengerjaan Cuaca Desa

Centang `[x]` setelah selesai. Kerjakan berurutan per fase. Dokumen terkait: `PRD.md` (kebutuhan), `STYLE.md` (visual), `MCP.md` (alat bantu Claude Code).

---

## Fase 0 — Setup proyek

- [x] `flutter create cuaca_desa --platforms=android` lalu atur nama paket (paket `id.cuacadesa.cuaca_desa`)
- [x] Tambah dependensi: `flutter_riverpod`, `dio`, `hive` + `hive_flutter` (atau `isar`), `geolocator`, `intl`
- [x] Daftarkan font (Poppins, Inter) di `assets/fonts` dan `pubspec.yaml`
- [x] Susun folder: `lib/core`, `lib/data`, `lib/features`, `lib/ui`
- [x] Atur `analysis_options.yaml` dan jalankan `flutter analyze` (harus bersih)
- [x] Pasang Dart/Flutter MCP (lihat `MCP.md`)

**Selesai jika:** aplikasi kosong berjalan di emulator/HP tanpa error.

## Fase 1 — Data BMKG

- [x] Panggil API prakiraan cuaca dengan satu kode `adm4` dan **simpan contoh respons asli** di `test/fixtures/`
- [x] Buat model data dari respons asli (jangan menebak nama bidang)
- [x] Buat `WeatherRepository` (ambil, parse, cache)
- [x] Penanganan error: timeout, tanpa internet, respons kosong, kode wilayah salah
- [x] Cache respons dengan waktu simpan; pakai cache jika masih segar (30–60 menit)
- [x] Unit test parsing memakai fixture

**Selesai jika:** repository mengembalikan prakiraan untuk satu desa dan tes lulus.

## Fase 2 — Pencarian lokasi

- [x] Siapkan data wilayah (nama desa/kelurahan → kode `adm4`) dari sumber yang lisensinya jelas
- [x] Layar pencarian dengan pencarian cepat (debounce)
- [x] Simpan lokasi favorit (maks. 5) dan lokasi utama
- [ ] GPS: minta izin "saat dipakai", cari wilayah terdekat — _izin & error teruji di emulator, pencocokan nama teruji unit test; posisi GPS emulator belum bisa diverifikasi, uji di HP nyata_
- [x] Layar pertama kali: pilih lokasi

**Selesai jika:** pengguna bisa mencari dan memilih desa, dan pilihan tersimpan setelah aplikasi ditutup.

## Fase 3 — Layar utama

- [x] Hero: suhu, kondisi, tinggi/rendah, ikon
- [x] Kartu per 3 jam (horizontal)
- [x] Kartu 3 hari
- [x] Kartu detail (kelembapan, angin, jarak pandang, awan)
- [x] Tarik untuk menyegarkan
- [x] Status offline + "diperbarui pukul …"
- [x] Footer atribusi BMKG
- [x] Terapkan tipografi dan kartu kaca dari `STYLE.md`

**Selesai jika:** semua data tampil benar dan sesuai respons BMKG.

## Fase 4 — Latar animatif

- [x] Peta kondisi BMKG → jenis latar (cerah, berawan, hujan, petir, kabut)
- [x] Gradien per kondisi dan waktu (4 fase hari) dengan cross-fade
- [x] Animasi: matahari, awan (parallax), hujan, petir, bintang, kabut
- [x] `RepaintBoundary` dan satu `AnimationController` bersama
- [x] Mode hemat daya (latar statis) dan hormati pengaturan "kurangi animasi"
- [ ] Ukur FPS di HP nyata (target ≥ 55) — _belum: gfxinfo kosong di emulator; ukur di HP nyata (bisa dengan `flutter run --profile` + DevTools)_

**Selesai jika:** semua kondisi punya latar yang jelas dan animasi lancar.

## Fase 5 — Pengaturan dan polesan

- [x] Layar pengaturan: satuan suhu, hemat daya, tentang/atribusi
- [x] Layar kosong, loading (skeleton), dan error yang ramah
- [x] Transisi halaman dan animasi angka suhu
- [x] Ikon aplikasi dan splash screen
- [x] Cek aksesibilitas: kontras, ukuran teks besar, label ikon

**Selesai jika:** aplikasi terasa utuh untuk pengguna baru.

## Fase 6 — Widget dan notifikasi (v1.1)

- [ ] Widget kecil (suhu + ikon) dengan `home_widget`
- [ ] Widget sedang (3 jam ke depan)
- [ ] `workmanager`: pembaruan data tiap ≤ 3 jam
- [ ] Notifikasi "hujan dalam 1–3 jam" untuk lokasi utama, dengan jam tenang
- [ ] Izin notifikasi Android 13+ dan panduan pengecualian baterai
- [ ] Uji di HP nyata minimal 24 jam

**Selesai jika:** widget terbarui sendiri dan notifikasi muncul sesuai data.

## Fase 7 — Tambahan (opsional)

- [ ] Peringatan dini cuaca BMKG (nowcast)
- [ ] Kartu gempa terkini
- [ ] Kartu saran harian ("Bawa payung")

## Fase 8 — Rilis

- [x] `flutter analyze` dan `flutter test` bersih
- [x] Ukur ukuran APK, gunakan `--split-per-abi` (arm64 19,3 MB, armv7 17,2 MB, x86_64 20,6 MB)
- [x] Buat keystore dan atur penandatanganan rilis (simpan keystore dengan aman, di luar repo) — keystore di `D:Codingmobilekeystoresaca-desa-release.jks`, build memakai env `CUACA_KEY_PROPERTIES`
- [x] `flutter build apk --release --split-per-abi`
- [ ] Pasang di HP nyata dan uji alur lengkap
- [ ] (Opsional) siapkan Play Console, kebijakan privasi, dan tangkapan layar

**Selesai jika:** APK rilis berjalan di HP nyata.

---

## Aturan kerja untuk Claude Code

1. Kerjakan satu fase per sesi, dan ringkas hasilnya di akhir.
2. Jangan menebak struktur respons BMKG; baca respons asli lebih dulu.
3. Jangan menulis kode wilayah dari ingatan; ambil dari data wilayah.
4. Pisahkan logika data dari UI agar mudah diuji.
5. Setelah tiap fase: `flutter analyze`, `flutter test`, lalu jalankan di emulator/HP.
6. Gunakan Dart MCP untuk menganalisis error, hot reload, dan membaca widget tree sebelum mengubah UI.
