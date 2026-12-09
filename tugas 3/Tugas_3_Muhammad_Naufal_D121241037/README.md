# Tugas 3 — Aplikasi Cuaca Real-Time (`CuacaKita`)

**Nama**: Muhammad Naufal  
**NIM**: D121241037  
**Mata Kuliah**: Pemrograman Mobile C  

Aplikasi cuaca sederhana, modern, dan informatif yang dibangun menggunakan **Flutter** dan mengonsumsi data cuaca real-time dari **Open-Meteo REST API** (gratis tanpa perlu API key khusus).

---

## 🚀 Fitur Utama
1. **Informasi Cuaca Real-Time**:
   - Suhu saat ini (`°C`) & suhu yang dirasakan (*apparent temperature*).
   - Kondisi cuaca (*Cerah, Cerah Berawan, Mendung, Berkabut, Gerimis, Hujan, Hujan Lebat, Badai Petir*, dsb.) dengan ikon dinamis dan gradasi tema adaptif (siang/malam & kondisi cuaca).
   - Kelembapan udara (`%`), kecepatan angin (`km/h`), dan curah hujan (`mm`).
2. **Pilihan Cepat Kota Populer**:
   - Makassar, Jakarta, Surabaya, Bandung, Denpasar, Yogyakarta.
3. **Pencarian Kota (Open-Meteo Geocoding API)**:
   - Pencarian kota secara real-time di seluruh Indonesia maupun mancanegara.
4. **Prakiraan 7 Hari ke Depan (7-Day Forecast)**:
   - Ramalan cuaca harian lengkap dengan ikon kondisi, curah hujan, serta perkiraan suhu terendah & tertinggi.
5. **Pull-to-Refresh & Error Handling**:
   - Tarik layar ke bawah atau tekan tombol refresh untuk memperbarui data cuaca.
   - Penanganan kondisi offline / gangguan jaringan lengkap dengan tombol **"Coba Lagi"**.

---

## 📁 Struktur Proyek
```text
Tugas_3_Muhammad_Naufal_D121241037/
├── lib/
│   ├── main.dart                         # Entry point aplikasi
│   ├── models/
│   │   └── weather_model.dart            # Model lokasi, cuaca saat ini, 7-day forecast & tema adaptif
│   ├── services/
│   │   └── open_meteo_service.dart       # Client Open-Meteo Forecast API & Geocoding API
│   └── screens/
│       └── weather_home_screen.dart      # UI utama cuaca + bottom sheet pencarian kota
└── pubspec.yaml
```

---

## ▶️ Cara Menjalankan
```powershell
cd "tugas 3\Tugas_3_Muhammad_Naufal_D121241037"
flutter pub get
flutter run -d web-server --web-port 8082
```
*(Atau `flutter run -d chrome` / `flutter run` di Android).*
