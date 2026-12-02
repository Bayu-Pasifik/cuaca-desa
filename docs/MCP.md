# MCP — Alat Bantu Claude Code untuk Cuaca Desa

MCP adalah "colokan" yang membuat Claude Code bisa mengoperasikan alat secara langsung. MCP dipakai **saat membuat aplikasi**. Aplikasi hasil akhir tidak membutuhkan MCP.

---

## 1. Dart and Flutter MCP server (wajib)

Server resmi dari tim Dart dan Flutter. Membuat Claude Code bisa:

- menganalisis dan memperbaiki error kode,
- menjalankan aplikasi dan hot reload,
- membaca widget tree dari aplikasi yang sedang berjalan,
- mengelola dependensi (`pub`) dan menjalankan tes.

Statusnya masih eksperimental, jadi perintah dan fiturnya bisa berubah. Jika ada yang tidak cocok, cek dokumentasi resmi di `docs.flutter.dev/ai/mcp-server`.

### Syarat

- Dart SDK **3.9 atau lebih baru** (cek dengan `dart --version`)
- Claude Code sudah terpasang

### Pasang

Jalankan di folder proyek:

```bash
claude mcp add --transport stdio dart -- dart mcp-server
```

### Cek

Di dalam Claude Code ketik:

```
/mcp
```

Server `dart` harus berstatus *connected*. Jika gagal, jalankan `dart mcp-server` langsung di terminal untuk melihat pesan errornya.

### Contoh perintah ke Claude Code

- "Jalankan aplikasi di emulator, lalu cek apakah ada error runtime."
- "Analisis proyek dan perbaiki semua warning."
- "Lihat widget tree layar utama dan cari penyebab overflow."
- "Tambahkan paket `dio`, lalu buat repository cuaca."
- "Hot reload setelah kamu mengubah warna gradien."

## 2. Pengujian UI langsung (opsional)

Ada MCP komunitas seperti **FlutterPilot** yang membuat Claude bisa mengambil tangkapan layar, mengetuk tombol, mengetik, dan scroll di aplikasi yang sedang berjalan. Versinya masih awal, jadi baca dokumentasinya di repositori sebelum memasang. Langkah umumnya:

1. Tambahkan paketnya sebagai `dev_dependencies` dan inisialisasi di `main.dart` (hanya untuk mode debug).
2. Tambahkan server di `.mcp.json` proyek.
3. Jalankan `flutter run --debug`, lalu minta Claude menguji alur.

Pakai ini setelah Fase 3 supaya ada layar yang bisa diuji.

## 3. MCP data cuaca (opsional, untuk riset)

Ada MCP komunitas untuk data BMKG (misalnya `bmkg-api-mcp`) yang membuat Claude bisa mengambil prakiraan, mencari wilayah, dan melihat peringatan cuaca langsung saat bekerja. Berguna untuk **melihat bentuk respons asli** dan mencoba beberapa desa. Namun aplikasi tetap memanggil API BMKG sendiri; jangan bergantung pada MCP ini di dalam aplikasi.

## 4. File `.mcp.json` (opsi lain)

Alih-alih perintah `claude mcp add`, kamu bisa menaruh konfigurasi di root proyek agar ikut tersimpan:

```json
{
  "mcpServers": {
    "dart": {
      "command": "dart",
      "args": ["mcp-server"]
    }
  }
}
```

## 5. Alur kerja harian

1. Sambungkan HP Android lewat USB (aktifkan *USB debugging*) atau buka emulator.
2. Mulai Claude Code di folder proyek, cek `/mcp`.
3. Minta Claude mengerjakan satu fase dari `TASK.md`.
4. Biarkan Claude menjalankan aplikasi, membaca error, dan memperbaikinya lewat Dart MCP.
5. Lihat hasilnya di HP, lalu beri umpan balik visual.
6. Centang task yang selesai.

## 6. Masalah umum

| Masalah | Penyebab | Solusi |
|---|---|---|
| `/mcp` tidak menampilkan `dart` | Dart SDK lama | Perbarui Flutter agar Dart ≥ 3.9 |
| Server gagal tersambung | `dart` tidak ada di PATH | Pastikan `dart --version` jalan di terminal yang sama |
| Hot reload tidak bekerja | Aplikasi belum berjalan dalam mode debug | Jalankan lewat `flutter run` atau minta Claude menjalankannya |
| Perangkat tidak terdeteksi | USB debugging mati atau driver | Cek `flutter devices` |
| Respons BMKG kosong | Kode `adm4` salah atau API sedang bermasalah | Coba kode lain, lalu cek cache dan pesan error |

## 7. Keamanan

- Pasang MCP hanya dari sumber yang kamu percaya (resmi atau repositori yang jelas).
- Jangan menyimpan kunci API atau keystore di dalam repositori.
- Baca izin yang diminta tiap server sebelum menyetujuinya.
