# Cuaca BMKG (v1.2.0)

Aplikasi cuaca Android berbasis Flutter yang memanfaatkan data terbuka BMKG (Badan Meteorologi, Klimatologi, dan Geofisika). Dikembangkan sebagai tugas mata kuliah **Pemrograman Komputer Bergerak** — Teknik Informatika, Universitas Sriwijaya.

## Fitur Utama
- **Cuaca Otomatis Berbasis GPS:** Deteksi lokasi otomatis hingga tingkat kelurahan/desa menggunakan kode wilayah `ADM4`.
- **Pencarian Lokasi & Favorit:** Pencarian wilayah seluruh Indonesia, penyimpanan lokasi favorit, serta *timestamp* pembaruan data dinamis.
- **Grafik & Prakiraan Detail:** Informasi prakiraan cuaca per jam, kondisi atmosfer, dan kustomisasi satuan pengukuran (`°C`/`°F` serta `km/jam`, `knot`, `m/s`).
- **Deteksi Zona Waktu Otomatis:** Penyesuaian label zona waktu (`WIB`, `WITA`, `WIT`) secara otomatis mengikuti kode provinsi wilayah aktif.
- **Pusat Notifikasi & Menu Ringkasan Cepat:** *Bottom sheet* peringatan dini cuaca otomatis dari data BMKG lengkap dengan indikator *unread* serta akses ringkasan cuaca cepat.
- **Tema Dinamis & Efek Atmosferik:** Mendukung mode **Gelap**, **Terang**, dan **Sistem** dengan palet warna adaptif (*frosted glass* & efek cahaya atmosferik).
- **Mode Offline & Uji Koneksi:** Penyimpanan *cache* lokal untuk akses saat *offline*, manajemen hapus *cache*, serta fitur uji koneksi (*ping*) langsung ke server `api.bmkg.go.id`.

## Versi yang Dipakai Tim
- **Flutter:** `3.50.x` (channel `stable`)
- **Dart:** `3.14.x` (bundel Flutter)
- Cek versi lokal dengan perintah: `flutter --version`

## Cara Menjalankan
1. Pasang Flutter `3.50.x` dan Android Studio (Android SDK).
2. Clone repositori:
   ```bash
   git clone [https://github.com/pirkive/cuaca.git](https://github.com/pirkive/cuaca.git)
   cd cuaca
   ```
3. Ambil dependensi:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```bash
   flutter run
   ```
   *(Tambahkan `--dart-define=USE_MOCK=true` untuk menjalankan dengan data tiruan).*
5. Build APK rilis (opsional):
   ```bash
   flutter build apk --release
   ```

## Struktur Singkat
```text
lib/            # Kode sumber utama (app, core, domain, data, services, presentation)
assets/         # Aset visual, ikon aplikasi, dan data pendukung
docs/           # Dokumentasi teknis dan catatan API
test/           # Unit test & widget test
tool/           # Skrip pembantu build database wilayah
```

## Alur Kontribusi
1. Buat branch fitur dari `develop`, contoh: `feature/dashboard-header`.
2. Rapikan format kode dengan `dart format .` dan pastikan `flutter analyze` bersih sebelum commit.
3. Buat commit dengan pesan yang jelas mengikuti konvensi (`feat:`, `fix:`, `style:`, `docs:`).
4. Buka Pull Request ke `develop` (atau dari `develop` ke `main` untuk rilis) dan pastikan *CI checks* lulus.

## Sumber Data
- **Cuaca & Peringatan Dini:** BMKG (Badan Meteorologi, Klimatologi, dan Geofisika) — [https://data.bmkg.go.id/](https://data.bmkg.go.id/)
- **Kode Wilayah (`ADM4`):** Kemendagri melalui repositori `cahyadsn/wilayah` (catatan verifikasi tersedia di `docs/api-notes.md`).
- *Catatan: Aplikasi ini dikembangkan untuk keperluan akademik dan bukan merupakan aplikasi resmi BMKG.*

## Tim Cuaca

| No | Nama | NIM | Peran & Kontribusi |
| :-: | :--- | :---: | :--- |
| 1 | **Niken Astuti** | `09021382429153` | Kerangka Utama Aplikasi, UI Dasar & Build Awal, Deteksi Zona Waktu Otomatis (`WIB`/`WITA`/`WIT`), Integrasi & Git Manager |
| 2 | **M. Iqbal Anugra Ramadhani** | `09021382429156` | Stabilitas API BMKG, Database Wilayah (`ADM4`), & Pengujian (*Unit/Widget Test*) |
| 3 | **Zaskia Ameylia Putri** | `09021382429152` | Sistem Tema Dinamis (*Light*/*Dark*/*Sistem*) & Palet Warna Adaptif |
| 4 | **Nabilla Safwan** | `09021382429159` | Pusat Notifikasi Peringatan Dini Cuaca & Menu Ringkasan Cepat |
| 5 | **Muhammad Fadhil Pratama** | `09021282429121` | Finalisasi Rilis `v1.2.0`, Sinkronisasi Footer, Tautan Portal BMKG & *Launcher Icon* |
| 6 | **Mahpira Putri Kania** | `09021382429137` | UI/UX Designer (Desain Antarmuka di Figma) |
| 7 | **Naufal Aldhian Sacca** | `09021382429151` | UI/UX Designer (Desain Antarmuka di Figma) |
