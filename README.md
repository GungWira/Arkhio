# Arkhio (Perpustakaan Kelas)

Arkhio adalah aplikasi Flutter lokal untuk mencatat buku, anggota, peminjaman, pengembalian, dan denda di perpustakaan kelas. Seluruh data tersimpan di perangkat memakai SQLite, jadi aplikasi tetap berjalan tanpa koneksi internet. Aplikasi ini dibuat untuk UAS mata kuliah Pemrograman Mobile (IF23P1903).

## Identitas Mahasiswa

| Keterangan | Data |
|---|---|
| Nama | Anak Agung Gede Putu Wiradarma |
| NIM | 2401020049 |
| Kelas | IFPAGI2 |
| Mata Kuliah | Pemrograman Mobile (IF23P1903) |
| Dosen Pengampu | Ida Bagus Kresna Sudiatmika, S.Kom., M.T. |
| Judul Aplikasi | Arkhio (Perpustakaan Kelas) |

## Fitur Aplikasi

### Fitur Wajib

- Pengelolaan data buku mencakup tambah, lihat detail, ubah, dan hapus untuk judul, penulis, ISBN 10 atau 13 digit, jumlah eksemplar, dan foto sampul opsional. Jika sampul tidak diunggah, aplikasi menampilkan motif sampul otomatis berdasarkan ISBN. Jumlah eksemplar yang tersedia dihitung langsung dari selisih total eksemplar dan pinjaman aktif.
- Pengelolaan data anggota menyimpan nama, NIM atau nomor anggota, nomor WhatsApp opsional, serta foto KTM opsional. Halaman detail anggota menampilkan kuota pinjaman aktif, total denda belum lunas, dan riwayat pinjaman.
- Pencatatan peminjaman dan pengembalian menghitung tanggal jatuh tempo otomatis 7 hari dari tanggal pinjam. Saat buku dikembalikan melewati batas waktu, aplikasi menghitung nominal denda dan memberi pilihan untuk melunasi denda saat itu juga atau mencatatnya sebagai belum lunas.
- Daftar pinjaman terlambat beserta dendanya tampil di Dashboard (bagian Perlu Perhatian dan Ringkasan Denda) dan pada tab Terlambat di halaman Pinjaman.
- Pencarian buku memakai pencocokan toleran salah ketik (fuzzy search) untuk judul, penulis, dan ISBN, lengkap dengan filter status Semua, Tersedia, dan Dipinjam Semua.

### Bonus dan Fitur Tambahan

- Pemindai barcode ISBN memakai `mobile_scanner` untuk mengisi kolom ISBN pada form buku, mencari buku di katalog, dan memilih buku pada form transaksi peminjaman.
- Pemindai teks OCR offline memakai `google_mlkit_text_recognition` dan `image_picker` untuk membaca teks dari sampul buku atau KTM. Baris teks yang terbaca dapat dipilih berurutan, digabung, lalu diatur format hurufnya (huruf kecil, huruf besar, kapital awal, atau teks asli).
- Pengingat keterlambatan ke WhatsApp menyusun daftar buku pinjaman aktif beserta total denda berjalan lalu membukanya lewat `url_launcher`, dengan cadangan menu bagikan dari `share_plus`.
- Import anggota massal dari file Excel (`.xlsx`) melalui halaman Anggota, termasuk opsi mengunduh file template.
- Laporan sirkulasi dan rekap denda berdasarkan periode Harian, Mingguan, Bulanan, dan Semua, beserta daftar buku yang paling sering dipinjam dan ekspor ke format PDF serta Excel.
- Onboarding 3 slide dan autentikasi pengurus lokal memakai `shared_preferences`, termasuk opsi mendaftar akun baru di perangkat.

## Aturan Bisnis

Aturan peminjaman dan perhitungan denda ditulis sebagai kelas Dart biasa tanpa widget di [lib/logic/loan_rules.dart](lib/logic/loan_rules.dart) melalui kelas `LoanPolicy` dan `LoanRules`:

- Satu anggota maksimal meminjam 3 buku aktif secara bersamaan.
- Lama peminjaman adalah 7 hari.
- Denda keterlambatan Rp1.000 per hari terlambat per buku, dengan batas maksimal Rp20.000 per buku.
- Anggota yang masih memiliki denda belum lunas tidak boleh meminjam buku baru.
- Buku tidak bisa dipinjam jika semua eksemplarnya sedang dipinjam (tersedia 0).

Pada pemasangan pertama, database lokal membuat data awal berisi 5 buku, 5 anggota, 8 pinjaman aktif (2 terlambat dengan total denda berjalan Rp10.000), dan 1 riwayat selesai agar seluruh alur dapat langsung diuji.

## Struktur Proyek

```text
lib/
├── main.dart
├── app.dart
├── router/        # Konfigurasi navigasi go_router (13 layar + splash)
├── theme/         # Palet warna, tipografi, dan ThemeData
├── models/        # Book, Member, dan Loan dengan fromMap dan toMap
├── logic/         # Pure Dart: LoanRules, FuzzySearch, ReminderFormatter, TextCaseFormatter
├── services/      # SQLite (DatabaseHelper, Book, Member, Loan), Auth, OCR, Cover, Excel, Report, Share
├── providers/     # State management Riverpod (auth_provider, library_providers)
├── screens/       # 13 layar (Onboarding, Login, Home, Books, BookDetail, BookForm, Loans, LoanForm, Members, MemberDetail, MemberForm, IsbnScanner, Reports)
└── widgets/       # GlassCard, GlassNavBar, MeshBackground, ArkhioPatterns, StateViews, StatusBadge, ReturnLoanDialog, OcrPickerSheet

test/
├── loan_rules_test.dart       # 9 unit test aturan denda dan kelayakan pinjam (termasuk 4 contoh uji wajib)
├── fuzzy_search_test.dart     # 6 unit test fuzzy search, format pengingat WA, dan format teks OCR
└── database_and_ui_test.dart  # 2 tes CRUD SQLite + 2 widget test alur navigasi dan OCR sheet
```

## Teknologi Utama

- Flutter stable dan Dart 3 (`sdk: ^3.11.5`)
- State management dengan `flutter_riverpod`
- Navigasi dengan `go_router`
- Penyimpanan lokal dengan `sqflite` dan `shared_preferences`
- Pemindai barcode ISBN dengan `mobile_scanner` dan OCR offline dengan `google_mlkit_text_recognition`
- Ekspor dan import berkas dengan `pdf`, `excel`, `file_picker`, `share_plus`, dan `url_launcher`

## Akun Pengurus Bawaan

Setelah melewati 3 slide onboarding, masuk ke aplikasi memakai akun bawaan berikut atau buat akun baru lewat tombol Daftar pada halaman login:

- Email: `admin@arkhio.id`
- Password: `arkhio123`

## Cara Menjalankan

Pastikan Flutter versi stable dan Dart 3 sudah terpasang di perangkat.

```bash
flutter pub get
flutter run
```

Untuk mengecek kualitas kode dan menjalankan seluruh 19 unit serta widget test:

```bash
flutter analyze
flutter test
```

Untuk membuat file APK release:

```bash
flutter build apk --release
```

File APK hasil build akan tersimpan di `build/app/outputs/flutter-apk/app-release.apk`.

## Screenshot Aplikasi (13 Layar)

### Alur Masuk dan Navigasi Utama

| 1. Onboarding | 2. Login | 3. Dashboard (Home) |
|---|---|---|
| ![Onboarding](docs/screenshots/01-onboarding.png) | ![Login](docs/screenshots/02-login.png) | ![Dashboard](docs/screenshots/03-home.png) |

### Katalog dan Pengelolaan Buku

| 4. Katalog Buku | 5. Detail Buku | 6. Tambah / Edit Buku |
|---|---|---|
| ![Katalog Buku](docs/screenshots/04-books.png) | ![Detail Buku](docs/screenshots/05-book-detail.png) | ![Form Buku](docs/screenshots/06-book-form.png) |

### Peminjaman dan Data Anggota

| 7. Pinjaman & Denda | 8. Transaksi Peminjaman | 9. Data Anggota |
|---|---|---|
| ![Pinjaman dan Denda](docs/screenshots/07-loans.png) | ![Form Peminjaman](docs/screenshots/08-loan-form.png) | ![Data Anggota](docs/screenshots/09-members.png) |

### Detail Anggota, Pemindai ISBN, dan Laporan

| 10. Detail Anggota | 11. Tambah / Edit Anggota | 12. Scan Barcode ISBN | 13. Laporan & Ekspor |
|---|---|---|---|
| ![Detail Anggota](docs/screenshots/10-member-detail.png) | ![Form Anggota](docs/screenshots/11-member-form.png) | ![Scan Barcode ISBN](docs/screenshots/12-isbn-scanner.png) | ![Laporan dan Ekspor](docs/screenshots/13-reports.png) |
