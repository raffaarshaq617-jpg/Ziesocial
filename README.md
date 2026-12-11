<<<<<<< HEAD
# ZieSocial

Aplikasi sosial media berbasis Flutter (Material 3) dengan pola arsitektur MVVM (`provider`), dukungan mode terang dan gelap, serta dukungan backend opsional dengan fallback data lokal.

## Prasyarat

- Flutter SDK (channel stable, Dart SDK `^3.12.2`)
- Android SDK / Emulator Android atau Chrome / perangkat fisik untuk menjalankan aplikasi

## Cara Install dan Menjalankan

1. Masuk ke folder proyek:
   ```bash
   cd ziesocial
   ```
2. Pasang dependensi package:
   ```bash
   flutter pub get
   ```
3. Periksa analisis statis kode:
   ```bash
   flutter analyze
   ```
4. Jalankan seluruh unit dan widget test:
   ```bash
   flutter test
   ```
5. Jalankan aplikasi di perangkat/emulator/browser yang tersedia:
   ```bash
   flutter run
   ```
   Untuk web di Chrome:
   ```bash
   flutter run -d chrome
   ```

## Fitur Utama

- **Autentikasi & Sesi**: Splash cek sesi tersimpan (`shared_preferences`), Register, Login, dan Logout dengan dialog konfirmasi.
- **Beranda & Postingan**: Feed kartu terpisah, buat postingan dengan pratinjau gambar (`image_picker`), edit caption (maks. 300 karakter dengan penanda `diedit`), hapus postingan dengan konfirmasi, like/unlike dengan animasi skala ringan, dan komentar (tambah & hapus untuk pemilik komentar atau pemilik postingan).
- **Profil & Follow**: Profil pribadi dan profil pengguna lain dengan statistik 3 kartu kecil (`Postingan`, `Pengikut`, `Mengikuti`), daftar Pengikut/Mengikuti, edit nama/username/foto profil dengan validasi format & ukuran (maks. 2 MB), serta validasi username unik.
- **Interaksi & Fitur Sosial**: Story (layar penuh, progress bar, auto-lanjut 5 detik, buat story foto/video), Reels (feed vertikal, like, komentar, bagikan, putar/jeda), Repost & Kutip dengan komentar, Chat, Notifikasi, Pencarian (debounce 300 ms, riwayat, tab Akun & Postingan), dan Explore (grid mosaik & chip kategori).
- **Pengaturan & Privasi**: Simpan postingan (Bookmark), Mode Gelap (`Terang` / `Gelap` / `Ikuti Sistem`), Akun Privat, Arsip postingan, dan Blokir akun.

## Struktur Folder Utama

- `lib/core/` — Tema terpusat (`AppTheme`), konstanta API, helper jaringan & video.
- `lib/model/` — Model data (`UserModel`, `PostModel`, `CommentModel`, dll.).
- `lib/viewmodel/` — State management berbasis `ChangeNotifier` (`provider`).
- `lib/view/` — Layar aplikasi.
- `lib/widget/` — Komponen reusable (`AppCard`, `AppAvatar`, `FloatingNavBar`, `AppButton`, `AppTextField`, `EmptyState`, dll.).
- `test/` — Unit dan widget test.
=======
# Ziesocial
>>>>>>> dc6eb00065a0b42fa519818d930d51dc702c1cbb
