# Arkhio - Perpustakaan Kelas

Aplikasi Flutter lokal (offline-first) untuk mengelola peminjaman buku perpustakaan kelas. Dibuat untuk memenuhi tugas UAS mata kuliah Pemrograman Mobile (IF23P1903), Kelas TI PAGI2 (Kelas B).

## Identitas Mahasiswa

- **Nama**: `<Isi Nama Lengkap Anda>`
- **NIM**: `<Isi NIM Anda>`
- **Kelas**: TI PAGI2 (Kelas B)
- **Dosen Pengampu**: Ida Bagus Kresna Sudiatmika, S.Kom., M.T.
- **Judul Aplikasi**: Arkhio (Perpustakaan Kelas)

## Fitur Utama

1. **Data Buku (CRUD & Ketersediaan)**: Tambah, lihat detail, ubah, dan hapus data buku (judul, penulis, ISBN, jumlah eksemplar) beserta status eksemplar tersedia yang dihitung otomatis.
2. **Data Anggota (CRUD)**: Kelola nama dan NIM/nomor anggota, lengkap dengan jumlah pinjaman aktif dan total denda belum lunas.
3. **Peminjaman & Pengembalian Buku**: Catat transaksi pinjaman, hitung jatuh tempo otomatis (7 hari), hitung denda keterlambatan saat pengembalian, dan tandai denda lunas.
4. **Daftar Pinjaman Terlambat & Denda**: Pantau semua pinjaman yang melewati batas waktu beserta denda berjalannya di Dashboard dan layar Pinjaman.
5. **Pencarian Buku & Filter Status**: Pencarian toleran salah ketik (**Fuzzy Search**) berdasarkan judul, penulis, atau ISBN, ditambah filter `Semua`, `Tersedia`, dan `Dipinjam Semua`.
6. **Bonus & Fitur Tambahan**:
   - **Scan Barcode ISBN** (`mobile_scanner`) untuk input ISBN di form buku maupun pencarian cepat.
   - **Scan Teks / OCR On-Device** (`google_mlkit_text_recognition` + `image_picker`) untuk memindai sampul buku (`Scan Cover`) dan Kartu Tanda Mahasiswa (`Scan KTM`) secara offline.
   - **Tombol Ingatkan** (`share_plus`) untuk mengirim pesan pengingat keterlambatan dan nominal denda ke WhatsApp atau aplikasi pesan lain.

## Aturan Bisnis

Seluruh aturan bisnis ditulis dalam kelas Dart murni di [lib/logic/loan_rules.dart](lib/logic/loan_rules.dart) tanpa ketergantungan widget Flutter:

- Maksimal **3 buku aktif** per anggota dalam satu waktu.
- Lama peminjaman **7 hari**.
- Denda keterlambatan **Rp1.000 per hari** terlambat per buku, dengan batas maksimal **Rp20.000 per buku**.
- Anggota yang masih memiliki **denda belum lunas** tidak dapat meminjam buku baru.
- Buku dengan **semua eksemplar sedang dipinjam** (tersedia 0) tidak dapat dipinjam.

## Struktur Folder

```text
lib/
├── main.dart
├── app.dart
├── router/        # Konfigurasi navigasi go_router
├── theme/         # Warna biru Quarter-Arc, tipografi, ThemeData
├── models/        # Book, Member, Loan (fromMap & toMap)
├── logic/         # Pure Dart: LoanRules, FuzzySearch, ReminderFormatter
├── services/      # SQLite (sqflite), OCR ML Kit, Share
├── providers/     # State management Riverpod
├── screens/       # 9 layar (Dashboard, Buku, Pinjaman, Anggota, Form, Detail, Scanner)
└── widgets/       # MeshBackground, ArkhioPatterns (CustomPainter), GlassCard, StateViews
```

## Akun Pengurus (Admin Default)

Setelah menyelesaikan 3 slide onboarding, masuk ke aplikasi menggunakan akun pengurus default berikut (atau daftar akun baru langsung dari halaman login):

- **Email**: `admin@arkhio.id`
- **Password**: `arkhio123`

## Cara Menjalankan

Pastikan Flutter stable terbaru dan Dart 3 sudah terpasang.

```bash
cd uas
flutter pub get
flutter run
```

### Menjalankan Unit Test dan Analisis Kode

```bash
flutter analyze
flutter test
```

### Build APK Release

```bash
flutter build apk --release
```

File APK release akan dihasilkan di `build/app/outputs/flutter-apk/app-release.apk`.

## Screenshot Aplikasi

Tambahkan minimal 4 screenshot aplikasi dari perangkat Android/iOS ke folder `docs/screenshots/`:

| Dashboard | Katalog Buku | Pinjaman & Terlambat | Data Anggota |
|---|---|---|---|
| `docs/screenshots/01-home.png` | `docs/screenshots/02-books.png` | `docs/screenshots/03-loans.png` | `docs/screenshots/04-members.png` |
