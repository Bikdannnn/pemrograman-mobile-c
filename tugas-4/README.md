# Tugas 4 / Projek Akhir - FoodView (UI Modular Component & Screen)

Proyek Flutter aplikasi **FoodView** yang dibangun berdasarkan desain Figma (`Components.svg`, `USER.svg`, dan `PEMILIK RESTORAN.svg`) dengan arsitektur modular `component -> screen` di dalam `lib/ui/`.

---

## 📁 Struktur Direktori (`lib/ui/`)

```text
tugas-4/
├── assets/
│   └── images/                              # Aset branding: ilustrasi splash & header autentikasi
└── lib/
    ├── core/
    │   ├── advanced_dart/
    │   │   ├── api_state.dart               # Sealed classes, Generics, Exhaustive Pattern Matching & Records
    │   │   ├── extensions.dart              # Extension methods (Currency, String, DateTime)
    │   │   └── mixins.dart                  # ValidationMixin & SearchFilterMixin
    │   ├── network/                         # Client API (Foursquare, TheMealDB, RandomUser, DummyJSON)
    │   └── theme/
    │       └── app_theme.dart               # Palet warna Figma (#183A1D, #F0A04B, #D9750B, #FEFBE9, #E1EEDD)
    ├── data/
    │   └── services/                        # Firebase Hybrid Auth, lokasi GPS & Open Culinary API
    ├── ui/
    │   ├── components/                      # Modular UI Components (dari Components.svg)
    │   │   ├── components.dart              # Barrel export seluruh komponen
    │   │   ├── foodview_search_bar.dart     # Search bar putih ber-outline oranye + tombol filter
    │   │   ├── foodview_filter_dialog.dart  # Kartu Filter (Jarak, Harga, Jam Operasional) & Filter Chip
    │   │   ├── foodview_buttons.dart        # Tombol utama, sekunder, tombol bulat Favorit (Heart) & Chat
    │   │   ├── foodview_dialogs.dart        # Popup status ("Filter diterapkan", "Berhasil Terkirim!", dsb.) & konfirmasi
    │   │   ├── foodview_star_rating.dart    # Baris bintang statis & pemilih 1-5 bintang interaktif
    │   │   ├── foodview_restaurant_cards.dart # Kartu Restoran, Top of the Week, Riwayat & Restoran Favorit
    │   │   ├── foodview_menu_cards.dart     # Kartu Menu Favoritku, Grid Menu 2 Kolom & Kartu Menu Pemilik Restoran
    │   │   ├── foodview_chat_review_tiles.dart # Tile Komentar Ulasan, Daftar Chat, Chat Bubble & Notifikasi
    │   │   ├── foodview_map_card.dart       # Kartu peta OpenStreetMap + overlay "Lihat di Maps"
    │   │   └── foodview_bottom_nav.dart     # Bottom Navigation Bar User & Pemilik Restoran
    │   ├── view_models/
    │   │   └── foodview_ui_state.dart       # State Management (Provider ChangeNotifier)
    │   └── screens/                         # Modular Screens (dari USER.svg & PEMILIK RESTORAN.svg)
    │       ├── splash/
    │       │   └── splash_screen.dart       # Splash screen 3 tahap (#FEFBE9 -> Ilustrasi -> FoodView)
    │       ├── user/                        # Layar Role USER (USER.svg)
    │       │   ├── user_main_screen.dart
    │       │   ├── user_home_screen.dart
    │       │   ├── user_search_screen.dart
    │       │   ├── user_restaurant_detail_screen.dart
    │       │   ├── user_menu_detail_screen.dart
    │       │   ├── user_location_picker_screen.dart # Pilih lokasi manual via Nominatim
    │       │   ├── user_auth_screen.dart
    │       │   └── user_profile_screen.dart
    │       └── owner/                       # Layar Role PEMILIK RESTORAN (PEMILIK RESTORAN.svg)
    │           ├── owner_main_screen.dart
    │           ├── owner_auth_screen.dart
    │           ├── owner_restaurant_form_screen.dart # Entri restoran + impor dari API
    │           ├── owner_notification_screen.dart
    │           └── owner_profile_screen.dart
    └── main.dart                            # Entry point aplikasi
```

---

## 🚀 Cara Menjalankan

```bash
cd tugas-4
flutter pub get
flutter run --dart-define=FOURSQUARE_API_KEY=<kunci-api-anda>
```

Tanpa `FOURSQUARE_API_KEY`, daftar restoran dari Foursquare kosong. Aplikasi
menampilkan empty state dan tidak memakai data contoh.

## 🔌 Sumber Data

Semua data yang tampil berasal dari API atau input pengguna:

- **Foursquare Places API** — restoran, alamat, dan koordinat.
- **DummyJSON Recipes & TheMealDB** — katalog menu, bahan, dan kalori.
- **RandomUser.me & DummyJSON Comments** — nama, foto, dan komentar ulasan.
- **Open-Meteo & OpenStreetMap Nominatim** — cuaca, geocoding alamat, dan nama wilayah.
- **Firebase Auth / Local Auth** — akun pengguna dan pemilik restoran.

Entri restoran pemilik disimpan ke koleksi Firestore `restaurants` dan
disinkronkan ke `owners`. Tanpa kredensial Firebase, entri disimpan di
perangkat. Formulir entri dapat mengimpor data dari Foursquare atau Nominatim.

Lokasi diambil dari GPS. Jika GPS tidak tersedia, aplikasi memakai perkiraan
dari alamat IP. Perkiraan IP hanya akurat sampai tingkat kota dan bisa salah
karena rute ISP. Ketuk chip lokasi di Beranda untuk mencari dan memilih wilayah
yang benar. Pilihan ini disimpan di perangkat.

Saat API gagal atau tidak tersedia, layar menampilkan empty state.
