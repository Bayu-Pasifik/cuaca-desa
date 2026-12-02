# STYLE — Panduan Visual Cuaca Desa

Ikuti panduan ini saat membuat atau mengubah tampilan apa pun.

---

## 1. Arah visual

- **Latar animatif yang berubah sesuai cuaca dan waktu**, tetapi tetap bersih dan terbaca.
- Satu layar utama yang kuat; detail ada di bawahnya.
- Kartu transparan (kaca) di atas latar, bukan kotak solid.
- Gerakan halus dan tidak mengganggu. Animasi tidak boleh menutupi data.

## 2. Gradien latar per kondisi

Gradien vertikal (atas → bawah). Nilai di bawah adalah titik awal dan boleh disetel.

| Kondisi | Pagi | Siang | Sore | Malam |
|---|---|---|---|---|
| Cerah | `#FFD9A0` → `#8EC9F0` | `#4FA8E8` → `#B8E0FA` | `#FF9A5A` → `#6A5ACD` | `#0B1D3A` → `#2B3F73` |
| Berawan | `#D7DEE8` → `#9FB4CC` | `#8FA6BF` → `#C9D6E4` | `#B07C8C` → `#5E5E8A` | `#1A2338` → `#394862` |
| Hujan | `#7C8EA3` → `#4C5D72` | `#5C6F86` → `#3A4A5E` | `#5A5870` → `#2E3045` | `#10192B` → `#26324A` |
| Badai petir | `#4A5568` → `#1F2937` | `#3B4558` → `#1A2230` | `#3A3350` → `#17141F` | `#0A0F1C` → `#1A2236` |
| Kabut | `#D9DDE2` → `#A9B1BB` | `#C7CDD4` → `#9AA3AE` | `#B9A8AE` → `#7D7787` | `#2A3140` → `#4A5364` |

Transisi antar kondisi memakai cross-fade gradien 800–1200 ms.

## 3. Animasi cuaca

| Efek | Cara | Catatan |
|---|---|---|
| Matahari | Lingkaran glow + sinar berputar lambat | Posisi mengikuti jam |
| Awan | 3–5 bentuk lembut bergerak horizontal, kecepatan berbeda (parallax) | Opasitas 0.5–0.9 |
| Hujan | Garis tipis jatuh miring, 60–150 partikel | Jumlah bergantung intensitas |
| Petir | Kilatan layar singkat + garis bercabang acak | Jangan lebih sering dari tiap 6–10 dtk |
| Bintang | Titik kecil berkedip di malam hari cerah | 40–80 titik |
| Kabut | Lapisan gradien putih transparan bergeser pelan | |
| Tetes di kaca (opsional) | Shader sederhana saat hujan | Hanya di kualitas tinggi |

Prinsip:
- Gunakan `CustomPainter` dengan satu `AnimationController` bersama dan hindari banyak widget kecil yang beranimasi.
- Pakai `RepaintBoundary` untuk lapisan animasi.
- **Mode hemat daya:** latar menjadi gradien statis dengan 1 ikon animasi kecil.
- Hormati pengaturan sistem "kurangi animasi".

## 4. Tipografi

| Peran | Font | Ukuran |
|---|---|---|
| Suhu besar | **Poppins** Light/Thin | 88–110 sp |
| Judul dan lokasi | **Poppins** SemiBold | 20–24 sp |
| Teks isi | **Inter** Regular/Medium | 14–16 sp |
| Angka kecil (jam, persen) | **Inter** Medium, tabular figures | 12–14 sp |

Font dipaket di dalam aplikasi (`assets/fonts`), bukan diunduh saat berjalan.

## 5. Warna UI

| Peran | Nilai |
|---|---|
| Teks utama | Putih `#FFFFFF`, opasitas 100% |
| Teks sekunder | Putih opasitas 72% |
| Kartu kaca | `rgba(255,255,255,0.14)` + blur 20 + garis tepi `rgba(255,255,255,0.22)` |
| Aksen | `#4FD1C5` (teal) |
| Peringatan | `#F6AD55` |
| Bahaya | `#FC8181` |

Pada latar terang (cerah siang), tambahkan lapisan gelap tipis (`rgba(0,0,0,0.12)`) di belakang teks agar kontras tetap ≥ 4.5:1. Uji tiap kombinasi latar.

## 6. Komponen

- **Header:** nama desa, kecamatan/kabupaten kecil di bawahnya, tombol ganti lokasi.
- **Hero:** suhu besar, kondisi (teks), suhu tertinggi/terendah, ikon cuaca besar.
- **Kartu per jam:** daftar horizontal, tiap item jam + ikon + suhu + peluang hujan.
- **Kartu harian:** 3 baris, ikon + kondisi + rentang suhu.
- **Kartu detail:** grid 2 kolom (kelembapan, angin, jarak pandang, tutupan awan).
- **Kartu saran:** satu kalimat ramah ("Bawa payung hari ini").
- **Footer:** "Sumber data: BMKG" dan waktu pembaruan terakhir.
- Sudut kartu `20`, jarak antar kartu `12`, padding layar `16`.

## 7. Ikon

- Gunakan ikon cuaca dari BMKG bila lisensi dan format memungkinkan, atau set ikon sendiri (Lottie/SVG) yang konsisten.
- Ukuran: hero 96–128, daftar 32–40.
- Ikon malam dan siang dibedakan.

## 8. Gerak UI

- Transisi halaman: fade + geser 12 px, 250–300 ms, `Curves.easeOutCubic`.
- Angka suhu berubah dengan animasi hitung (tween) saat lokasi berganti.
- Tarik-untuk-segarkan memakai indikator sendiri (ikon awan berputar).
- Haptic ringan saat mengganti lokasi.

## 9. Dark/light

Latar sudah menyesuaikan cuaca dan waktu, jadi **tidak perlu** tema gelap/terang terpisah. Halaman pengaturan dan dialog mengikuti tema sistem.

## 10. Hal yang dihindari

- Animasi yang menutupi angka suhu
- Warna jenuh yang membuat teks sulit dibaca
- Partikel berlebihan di HP lama (selalu sediakan mode hemat daya)
- Teks kecil (< 12 sp) di atas latar bergerak tanpa kartu
- Mengunduh font atau ikon dari internet saat berjalan
