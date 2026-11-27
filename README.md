# Air Quality App

Aplikasi Flutter untuk mengecek kualitas udara (AQI) per kota. Pengguna mengetik nama kota, lalu aplikasi menampilkan nilai AQI, kategorinya, saran kesehatan, dan kadar polutan utama.

Proyek ini adalah **Tugas 3** mata kuliah **Pemrograman Mobile**, Teknik Informatika, Universitas Hasanuddin.

- Nama: Gabriel Tan
- NIM: D121241071

## Pemenuhan Kriteria Tugas

| Kriteria | Implementasi | File terkait |
| --- | --- | --- |
| REST API | Data diambil lewat paket `http` dari WAQI (`api.waqi.info`) sebagai sumber utama. Kalau kota tidak punya stasiun WAQI, dipakai Open-Meteo sebagai fallback (geocoding dan air quality). | `lib/services/air_quality_service.dart`, `lib/services/open_meteo_service.dart` |
| Asynchronous UI | `FutureBuilder<AirQuality>` di `HomeScreen` menangani tiga state: Loading (`_buildLoading`), Success (`_buildResult`), dan Error (`_buildError`, dengan tombol "Coba Lagi"). Future disimpan di state (`_futureAirQuality`) dan dibuat lewat `_search()`, bukan di dalam `build()`. | `lib/screens/home_screen.dart` |
| Local Storage | `SharedPreferences` dengan dua key: `last_city` (kota terakhir, dimuat otomatis saat aplikasi dibuka) dan `recent_cities` (maksimal 5 riwayat, ditulis Title Case, tanpa duplikat). | `lib/services/storage_service.dart` |

## Fitur

- Cari kota lewat kolom pencarian (tombol cari atau Enter di keyboard).
- Kota terakhir yang berhasil dicari dimuat otomatis saat aplikasi dibuka.
- Latar belakang berwarna sesuai kategori AQI, dengan garis angin yang bergerak pelan (warna garis mengikuti warna AQI).
- Angka AQI besar dengan animasi count-up, plus label kategori dalam bentuk pill berwarna.
- Bar skala AQI (0-500) dengan penanda posisi nilai saat ini.
- Saran kesehatan singkat sesuai kategori.
- Tile polutan: polutan dominan, PM2.5, dan PM10. Satuan PM mengikuti sumber data: WAQI = indeks, Open-Meteo = µg/m³.
- Label sumber data di bagian bawah hasil, beserta keterangan lokasi (nama stasiun untuk WAQI, negara untuk Open-Meteo).
- Tampilan awal berisi legenda skala kualitas udara (6 kategori) dan chip kota populer (Makassar, Jakarta, Denpasar, Surabaya, Bandung). Chip kota populer hanya tampil kalau riwayat masih kosong.
- Riwayat pencarian dalam bentuk chip yang bisa diketuk.
- Pull-to-refresh untuk memuat ulang kota terakhir.
- Pesan error berbahasa Indonesia (tidak ada koneksi, timeout, kota tidak ditemukan, token tidak valid, dan lainnya) dengan tombol "Coba Lagi".

## Sumber Data & Alur Fallback

Beberapa kota, misalnya Makassar, tidak punya stasiun pemantau di WAQI. Karena itu aplikasi memakai WAQI sebagai sumber utama dan Open-Meteo sebagai cadangan otomatis.

Alur `AirQualityService.fetchByCity(city)` saat token WAQI tersedia:

1. Coba WAQI dengan nama kota sesuai yang diketik.
2. Kalau WAQI menjawab kota tidak ditemukan, lakukan geocoding lewat Open-Meteo untuk mendapat nama kota yang sudah terkoreksi dan koordinatnya.
3. Kalau nama terkoreksi berbeda dari yang diketik (misalnya "Jakart" menjadi "Jakarta"), coba WAQI sekali lagi dengan nama terkoreksi itu.
4. Kalau WAQI tetap tidak menemukan, ambil data kualitas udara dari Open-Meteo memakai koordinat dari langkah 2.

Tanpa token WAQI, aplikasi langsung memakai Open-Meteo (geocoding lalu air quality).

Hanya kasus "kota tidak ditemukan" yang memicu langkah berikutnya. Error lain (timeout, koneksi terputus, token tidak valid) langsung ditampilkan sebagai error dan tidak di-fallback.

Atribusi data:

- Data kualitas udara dari [World Air Quality Index Project](https://aqicn.org) (aqicn.org).
- Data dari [Open-Meteo](https://open-meteo.com) (CC BY 4.0).

## Cara Menjalankan

### Prasyarat

- Flutter 3.47.2 (Dart 3.13.2). Constraint SDK di `pubspec.yaml`: `sdk: ^3.13.2`.
- Token API WAQI (gratis, opsional).

### Langkah

1. Install dependensi:

   ```bash
   flutter pub get
   ```

2. Ambil token WAQI gratis di <https://aqicn.org/data-platform/token/>.

3. Jalankan aplikasi (contoh di Chrome):

   ```bash
   flutter run -d chrome --dart-define=WAQI_TOKEN=<TOKEN_WAQI_KAMU>
   ```

Token dibaca lewat `String.fromEnvironment('WAQI_TOKEN')`, jadi tidak disimpan di dalam kode. Jangan menulis token asli ke file yang ikut di-commit.

Kalau dijalankan tanpa `--dart-define`, aplikasi tetap bisa dipakai, tetapi semua datanya berasal dari Open-Meteo.

### Testing

```bash
flutter analyze
flutter test
```

`flutter test` menjalankan smoke test yang memastikan aplikasi tampil (judul dan tampilan awal), tanpa memanggil API sungguhan.

## Struktur Folder

```
lib/
├── main.dart                        # Entry point, MaterialApp (Material 3, seed biru)
├── models/
│   └── air_quality.dart             # Model AirQuality, parsing WAQI/Open-Meteo, kategori, warna, saran kesehatan
├── screens/
│   └── home_screen.dart             # Layar utama: pencarian, FutureBuilder, tampilan awal/loading/error/hasil
├── services/
│   ├── air_quality_service.dart     # Alur utama ambil data: WAQI + fallback Open-Meteo
│   ├── open_meteo_service.dart      # Geocoding dan data kualitas udara dari Open-Meteo
│   ├── storage_service.dart         # SharedPreferences: last_city dan recent_cities
│   └── exceptions.dart              # CityNotFoundException (pemicu fallback)
├── utils/
│   └── text_utils.dart              # Helper toTitleCase
└── widgets/
    ├── aqi_scale_bar.dart           # Bar skala AQI dengan penanda nilai
    ├── pollutant_tile.dart          # Kotak kecil label, nilai, dan satuan polutan
    └── wind_background.dart         # Latar garis angin beranimasi

test/
└── widget_test.dart                 # Smoke test tampilan awal (tanpa panggilan API)
```

## Screenshot

| Tampilan awal | Hasil WAQI (Jakarta) | Hasil fallback Open-Meteo (Makassar) |
| --- | --- | --- |
| ![Tampilan awal](docs/screenshots/awal.png) | ![Jakarta](docs/screenshots/jakarta.png) | ![Makassar](docs/screenshots/makassar.png) |
