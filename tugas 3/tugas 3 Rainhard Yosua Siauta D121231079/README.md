# Tugas 3 — Cari Buku

**Nama** Rainhard Yosua Siauta  
**NIM** D121231079  
**Mata kuliah** Pemrograman Mobile Kelas C

Aplikasi Flutter untuk mencari buku berdasarkan judul. Hasil menampilkan judul, penulis, dan tahun terbit pertama dari [Open Library Search API](https://openlibrary.org/dev/docs/api/search). API ini tidak memerlukan kunci.

## Menjalankan proyek

Dari root repositori, jalankan:

```powershell
cd "tugas 3/tugas 3 Rainhard Yosua Siauta D121231079"
flutter pub get
flutter run -d chrome
```

Untuk Android, sambungkan perangkat atau nyalakan emulator, lalu jalankan `flutter run`. Gunakan `flutter devices` untuk melihat ID perangkat jika perlu memilih target.

## Alur pencarian

1. Masukkan judul, misalnya **Laskar Pelangi**, lalu tekan **Cari**.
2. Layanan mengirim permintaan HTTP GET ke Open Library dan membaca data JSON.
3. Aplikasi memetakan hasil ke model `Buku` dan menampilkan maksimal 20 hasil. Jika koneksi bermasalah, halaman menyediakan tombol **Coba lagi**.

Kode antarmuka ada di `lib/screens/`, model buku di `lib/models/`, dan permintaan HTTP di `lib/services/`.
