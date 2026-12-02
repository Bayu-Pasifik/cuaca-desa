# PRD — Aplikasi Cuaca Lokal (Flutter, Android)

> Nama kerja: **Cuaca Desa** (bisa diganti)
> Stack: Flutter + Dart · Data: API terbuka BMKG · Dikerjakan di Claude Code dengan Dart/Flutter MCP

---

## 1. Ringkasan

Aplikasi cuaca Android yang fokus pada **tingkat desa/kelurahan** di Indonesia. Datanya dari BMKG, tampilannya memakai animasi cuaca yang halus (hujan, awan, matahari, malam berbintang). Aplikasi ini ringan, jalan offline dengan data terakhir, dan punya widget layar utama serta notifikasi hujan.

## 2. Masalah dan peluang

- Banyak aplikasi cuaca memakai data global yang kurang akurat untuk desa kecil.
- Data BMKG sudah terbuka sampai tingkat desa/kelurahan (kode `adm4`), tetapi belum banyak aplikasi yang menampilkannya dengan tampilan bagus.
- Cuaca dipakai setiap hari: jemur pakaian, berangkat kerja, kegiatan lapangan, dan acara.

## 3. Tujuan

| # | Tujuan | Ukuran sukses |
|---|---|---|
| G1 | Prakiraan akurat per desa | Menampilkan data BMKG sesuai `adm4` pilihan pengguna |
| G2 | Tampilan animatif dan enak dilihat | Animasi 60 FPS di HP Android menengah |
| G3 | Terpakai tiap hari | Ada widget layar utama dan notifikasi hujan |
| G4 | Tetap berguna tanpa internet | Data terakhir tersimpan dan ditandai "diperbarui pukul …" |
| G5 | Mematuhi aturan BMKG | Sumber data BMKG tercantum jelas di aplikasi |

## 4. Non-goals (v1)

- iOS (fokus Android dulu, tetapi Flutter memungkinkan nanti)
- Akun pengguna dan backend sendiri
- Peta radar interaktif (bisa di v2)
- Prediksi buatan sendiri; semua data berasal dari BMKG

## 5. Pengguna

Warga umum di Indonesia, terutama di luar kota besar, yang butuh cuaca per desa. Pengguna kedua: pembuat aplikasi sendiri (portofolio).

## 6. Fitur

### 6.1 Wajib (v1)

| ID | Fitur | Deskripsi |
|---|---|---|
| F1 | Pilih lokasi | Cari desa/kelurahan (nama atau wilayah) atau pakai GPS untuk menemukan wilayah terdekat |
| F2 | Cuaca saat ini | Suhu, kondisi, kelembapan, angin, jarak pandang |
| F3 | Prakiraan per 3 jam | Daftar horizontal untuk 24 jam ke depan |
| F4 | Prakiraan 3 hari | Ringkasan harian dengan ikon dan suhu |
| F5 | Latar animatif | Latar berubah sesuai kondisi dan waktu (pagi, siang, sore, malam) |
| F6 | Simpan banyak lokasi | Maksimal 5 lokasi favorit, geser untuk pindah |
| F7 | Cache offline | Simpan respons terakhir, tampilkan saat tanpa internet |
| F8 | Atribusi BMKG | Teks "Sumber data: BMKG" di layar utama atau tentang |
| F9 | Pengaturan | Satuan suhu (°C/°F), tema, tampilan animasi (hemat daya) |

### 6.2 Disarankan (v1.1)

| ID | Fitur | Deskripsi |
|---|---|---|
| F10 | Widget Android | Widget kecil (suhu + ikon) dan sedang (3 jam ke depan) |
| F11 | Notifikasi hujan | Pengingat "Hujan dalam 1–3 jam" untuk lokasi utama, dengan jam tenang |
| F12 | Peringatan dini | Menampilkan peringatan cuaca BMKG (nowcast) jika tersedia untuk wilayah |
| F13 | Info gempa terkini | Kartu gempa terbaru dari BMKG |
| F14 | Saran harian | Teks singkat: "Cocok jemur pakaian", "Bawa payung" berdasarkan data |

### 6.3 Nanti (v2)

Peta radar, berbagi kartu cuaca sebagai gambar, tema tambahan, bahasa daerah.

## 7. Sumber data

- **API publik BMKG:** `https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=<kode>`; kode `adm4` adalah kode wilayah tingkat desa/kelurahan.
- Respons berisi daftar prakiraan per 3 jam dengan bidang seperti suhu, kondisi cuaca, ikon, dan jarak pandang. **Periksa respons nyata** sebelum membuat model, jangan menebak nama bidangnya.
- **Wajib mencantumkan BMKG sebagai sumber data** di aplikasi.
- Data wilayah (nama ke kode `adm4`) disimpan sebagai berkas lokal atau diambil dari sumber wilayah yang lisensinya jelas. Jangan menuliskan kode wilayah dari ingatan; ambil dari data.
- Perhatikan pembatasan permintaan (rate limit): cache tiap respons, minimal 30–60 menit untuk prakiraan.

## 8. Alur utama

1. Pertama dibuka → pilih lokasi (cari atau GPS) → simpan.
2. Layar utama menampilkan cuaca saat ini + latar animatif.
3. Geser ke bawah untuk prakiraan per 3 jam dan 3 hari.
4. Tarik untuk menyegarkan; jika gagal tampilkan data cache + tanda "offline".
5. (v1.1) Tambah widget dan aktifkan notifikasi hujan di pengaturan.

## 9. Kebutuhan non-fungsional

| Aspek | Target |
|---|---|
| Performa | Buka < 2 dtk (data cache), animasi ≥ 55 FPS di HP menengah |
| Ukuran APK | < 25 MB (split per ABI) |
| Baterai | Pembaruan latar belakang maksimal tiap 3 jam, dan hemat daya bisa mematikan animasi |
| Android | Minimal Android 8.0 (API 26) |
| Aksesibilitas | Kontras teks ≥ 4.5:1, ukuran teks mengikuti pengaturan sistem, label untuk ikon |
| Privasi | Lokasi hanya diproses di perangkat; tidak ada pelacak |
| Bahasa | Bahasa Indonesia (v1) |

## 10. Arsitektur ringkas

- **State:** Riverpod
- **HTTP:** Dio dengan retry dan timeout
- **Penyimpanan lokal:** Hive atau Isar untuk cache dan lokasi favorit
- **Animasi:** `CustomPainter` + `AnimationController` (hujan, awan, bintang); Lottie/Rive opsional
- **Latar belakang:** `workmanager` (pembaruan berkala) dan `flutter_local_notifications`
- **Widget:** paket `home_widget`
- **Lokasi:** `geolocator` (izin saat dipakai saja)
- Struktur folder: `lib/core`, `lib/data` (api, model, repo), `lib/features` (home, search, settings), `lib/ui` (widget bersama, animasi)

## 11. Risiko

| Risiko | Dampak | Mitigasi |
|---|---|---|
| API BMKG berubah atau tidak stabil | Data kosong | Lapisan repository terpisah, cache, pesan error ramah |
| Rate limit | Gagal ambil data | Cache agresif, jangan polling berlebihan |
| Animasi berat di HP lama | Lag | Mode hemat daya, batasi jumlah partikel |
| Notifikasi latar belakang dibatasi pabrikan HP | Notifikasi tidak muncul | Panduan pengecualian baterai di pengaturan |
| Data wilayah salah | Lokasi tidak ketemu | Gunakan sumber wilayah resmi dan uji beberapa desa |

## 12. Kriteria selesai (v1)

- Pengguna bisa memilih desa, melihat cuaca saat ini, prakiraan 3 jam, dan 3 hari.
- Latar animatif berganti sesuai kondisi dan waktu.
- Cache offline berfungsi.
- Atribusi BMKG terlihat.
- APK release terpasang dan berjalan di HP Android nyata.
