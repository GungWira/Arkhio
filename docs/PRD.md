# PRD dan Design System: Arkhio (Perpustakaan Kelas)

Dokumen ini berisi spesifikasi produk, arsitektur teknis, aturan bisnis, dan rancangan design system untuk aplikasi Flutter **Arkhio**, proyek UAS mata kuliah Pemrograman Mobile (IF23P1903, Kelas TI PAGI2 / Kelas B).

## 1. Ringkasan produk

**Arkhio** adalah aplikasi mobile lokal (offline-first) untuk mencatat koleksi buku, data anggota kelas, transaksi peminjaman dan pengembalian, serta perhitungan denda keterlambatan secara otomatis. Semua data disimpan langsung di perangkat menggunakan SQLite (`sqflite`) sehingga tetap tersimpan setelah aplikasi ditutup dan dibuka kembali.

Target pengguna aplikasi ini adalah pengurus kelas atau koordinator perpustakaan mini di ruang kelas yang butuh pencatatan cepat tanpa koneksi internet dan tanpa input berulang.

### Target kesesuaian syarat UAS

| Syarat teknis UAS | Implementasi di Arkhio |
|---|---|
| Flutter stable terbaru & Dart 3 | Flutter 3.41.9 (stable) dan Dart 3.11.5 |
| Minimal 4 layar saling terhubung | 4 tab utama (Dashboard, Buku, Pinjaman, Anggota) + layar detail, form CRUD, dan layar Scan ISBN menggunakan `go_router` |
| Model dengan `fromMap` & `toMap` | `Book`, `Member`, dan `Loan` di `lib/models/` |
| Penyimpanan lokal permanen | `sqflite` dengan 3 tabel relasional (`books`, `members`, `loans`) |
| CRUD entitas utama | Tambah, lihat, ubah, dan hapus untuk Buku dan Anggota; buat pinjaman, kembalikan buku, dan lunasi denda untuk Pinjaman |
| Validasi form & pesan error jelas | Validasi per field pada form Buku, Anggota, dan Pinjam Buku dengan pesan langsung di bawah input |
| State management | `flutter_riverpod` (`AsyncNotifierProvider`) |
| Pemisahan logika dan tampilan | Folder `models/`, `logic/`, `services/`, `providers/`, `screens/`, `widgets/`, `theme/` |
| Aturan bisnis pure Dart + min. 5 unit test | Kelas `LoanRules` di `lib/logic/loan_rules.dart` dan `FuzzySearch` di `lib/logic/fuzzy_search.dart` (tanpa import Flutter) + 11 unit test di `test/` |
| State kosong, loading, dan error | Komponen reusable `EmptyStateView`, `LoadingStateView`, dan `ErrorStateView` di setiap layar data |
| Nol error pada `flutter analyze` | Strict lints aktif dan dicek sebelum rilis |
| Fitur bonus & nilai tambah | Scan barcode ISBN (`mobile_scanner`), Scan Teks / OCR on-device (`google_mlkit_text_recognition`), Fuzzy Search toleran typo, dan tombol Ingatkan via WhatsApp/Share (`share_plus`) |

---

## 2. Fitur dan ruang lingkup

### Fitur wajib

1. **Manajemen buku (CRUD + ketersediaan)**
   - Data buku menyimpan judul, penulis, ISBN, dan jumlah eksemplar total.
   - Status ketersediaan dihitung otomatis dari total eksemplar dikurangi jumlah pinjaman aktif untuk buku tersebut (`availableCopies = totalCopies - activeLoansCount`).
   - Pengguna bisa menambah, mengedit, dan menghapus buku. Buku yang masih sedang dipinjam tidak boleh dihapus (aplikasi menampilkan pesan alasan penolakan).
   - Validasi form: judul wajib diisi, penulis wajib diisi, ISBN wajib 10 atau 13 digit (boleh dengan strip, otomatis dinormalisasi), jumlah eksemplar minimal 1 dan tidak boleh lebih kecil dari jumlah yang sedang dipinjam saat edit.

2. **Pencarian buku dan filter status**
   - Kolom search real-time berdasarkan judul, penulis, atau ISBN dengan dukungan **Fuzzy Search** (toleran salah ketik).
   - Chip filter cepat: `Semua`, `Tersedia`, dan `Dipinjam Semua`.
   - Setiap kartu buku menampilkan badge ketersediaan (`Tersedia 2/3` atau `Habis 0/2`).

3. **Manajemen anggota (CRUD)**
   - Data anggota menyimpan nama lengkap dan NIM / nomor anggota (unik).
   - Halaman detail anggota menampilkan daftar pinjaman aktif, total denda belum lunas, dan riwayat pinjaman sebelumnya.
   - Anggota yang masih punya pinjaman aktif atau denda belum lunas tidak bisa dihapus sebelum diselesaikan.
   - Validasi form: nama minimal 2 karakter, NIM wajib diisi dan tidak boleh duplikat.

4. **Peminjaman dan pengembalian buku**
   - Peminjaman baru memilih anggota dan buku yang tersedia, lalu mencatat tanggal pinjam (`borrowedAt`) dan tanggal jatuh tempo otomatis (`dueDate = borrowedAt + 7 hari`).
   - Sebelum transaksi disimpan, sistem mengecek seluruh aturan bisnis lewat `LoanRules`. Jika ditolak, banner error langsung menjelaskan sebabnya (misalnya kuota 3 buku sudah penuh, ada denda belum lunas, atau stok buku habis).
   - Pengembalian buku mencatat tanggal kembali (`returnedAt`), menghitung denda otomatis lewat `LoanRules`, dan menampilkan ringkasan pengembalian (tepat waktu atau terlambat sekian hari + nominal denda).
   - Jika pengembalian menghasilkan denda, status denda tercatat `belum lunas` sampai pengurus menekan tombol `Lunasi Denda` (baik langsung saat pengembalian maupun nanti dari daftar denda atau profil anggota).

5. **Daftar pinjaman terlambat dan denda**
   - Segmen `Terlambat` pada layar Pinjaman menampilkan semua pinjaman aktif yang melewati jatuh tempo, lengkap dengan jumlah hari terlambat, estimasi denda berjalan, tombol `Kembalikan`, dan tombol `Ingatkan`.
   - Ringkasan total pinjaman terlambat dan total denda belum lunas juga muncul di layar Dashboard agar pengurus langsung melihat prioritas hari itu.

### Fitur bonus (dari ketentuan UAS)

- **Scan barcode ISBN (`mobile_scanner`)**
  - Tersedia di dua titik: tombol `Scan ISBN` di sebelah field ISBN pada form Tambah/Edit Buku untuk mengisi nomor ISBN otomatis, dan tombol `Scan` di sebelah search bar layar Buku untuk mencari buku berdasarkan barcode fisiknya.
  - Menyertakan fallback izin kamera yang jelas: jika izin ditolak, muncul pesan singkat beserta tombol untuk membuka pengaturan atau input manual.

### Fitur tambahan pilihan

1. **Fuzzy Search (pencarian toleran typo)**
   - Ditulis sebagai pure Dart di `lib/logic/fuzzy_search.dart` menggunakan kombinasi pencocokan substring dan jarak Levenshtein per token kata.
   - Contoh: mengetik `"algortima"` atau `"pemrogrman"` tetap menampilkan buku `"Algoritma & Pemrograman"`, dengan urutan hasil berdasarkan skor kemiripan tertinggi.
   - Dipakai di pencarian Katalog Buku (judul, penulis, ISBN) dan pencarian Data Anggota (nama, NIM). Berjalan 100% offline dan diuji dengan unit test.

2. **Scan Teks / OCR on-device (`google_mlkit_text_recognition` + `image_picker`)**
   - Memakai model ML Kit on-device sehingga jalan offline, gratis, dan tanpa API key.
   - Tersedia di dua form:
     - **Form Buku (`Scan Cover`)**: memotret sampul buku (berguna untuk buku lama atau diktat kuliah tanpa barcode ISBN), lalu menampilkan teks yang terbaca dalam bottom sheet agar pengguna bisa satu ketuk mengisi field `Judul` atau `Penulis`.
     - **Form Anggota (`Scan KTM`)**: memotret kartu mahasiswa untuk mengekstrak angka NIM (deteksi pola digit NIM otomatis) dan baris nama untuk mengisi form anggota dengan cepat.

3. **Tombol Ingatkan keterlambatan (`share_plus`)**
   - Muncul di setiap kartu pinjaman terlambat (baik di Dashboard maupun di tab `Terlambat` pada layar Pinjaman).
   - Mengetuk `Ingatkan` otomatis menyusun pesan pengingat yang sopan dan ringkas berisi nama anggota, judul buku, jumlah hari terlambat, dan nominal denda saat ini, lalu membuka share sheet perangkat (WhatsApp, Telegram, SMS, atau salin teks).
   - Contoh format pesan:
     `"Halo Budi, pengingat dari Arkhio: buku 'Clean Code' sudah melewati jatuh tempo 3 hari (denda sementara Rp3.000). Mohon segera dikembalikan ke perpustakaan kelas ya. Terima kasih."`

---

## 3. Aturan bisnis dan rencana unit test

Seluruh aturan bisnis diletakkan di `lib/logic/loan_rules.dart` sebagai kelas Dart murni tanpa dependensi Flutter UI. Konstanta aturan disimpan terpusat di satu tempat agar mudah diubah saat sesi demo dan tanya jawab di kelas (misalnya saat dosen meminta mengganti tarif denda atau lama pinjam lalu menjalankan ulang `flutter test`).

### Konstanta kebijakan (`LoanPolicy`)

```dart
class LoanPolicy {
  final int maxActiveLoans;
  final int loanDurationDays;
  final int finePerDay;
  final int maxFinePerBook;

  const LoanPolicy({
    this.maxActiveLoans = 3,
    this.loanDurationDays = 7,
    this.finePerDay = 1000,
    this.maxFinePerBook = 20000,
  });
}
```

### Daftar aturan

1. Satu anggota maksimal meminjam **3 buku** aktif secara bersamaan.
2. Lama pinjam standar adalah **7 hari** sejak tanggal pinjam.
3. Denda keterlambatan sebesar **Rp1.000 per hari** terlambat per buku.
4. Batas maksimal denda adalah **Rp20.000 per buku** (keterlambatan lebih dari 20 hari tetap dikenai Rp20.000).
5. Anggota yang masih memiliki **denda belum lunas** (`unpaidFine > 0`) ditolak saat ingin meminjam buku baru.
6. Buku dengan **semua eksemplar sedang dipinjam** (`availableCopies <= 0`) tidak dapat dipinjam.

### Daftar unit test (`test/loan_rules_test.dart` & `test/fuzzy_search_test.dart`)

| No | File uji | Skenario uji | Input | Hasil yang diharapkan |
|---|---|---|---|---|
| 1 | `loan_rules_test.dart` | Kembali di hari ke-7 (wajib) | Pinjam hari 0, kembali hari 7 | Terlambat 0 hari, denda Rp0 |
| 2 | `loan_rules_test.dart` | Kembali di hari ke-10 (wajib) | Pinjam hari 0, kembali hari 10 | Terlambat 3 hari, denda Rp3.000 |
| 3 | `loan_rules_test.dart` | Terlambat 30 hari (wajib) | Pinjam hari 0, kembali hari 37 (telat 30 hari) | Denda Rp20.000 (kena batas maksimal) |
| 4 | `loan_rules_test.dart` | Anggota sudah pinjam 3 buku (wajib) | `activeLoansCount = 3`, `unpaidFine = 0`, `availableCopies = 2` | Pinjaman ke-4 ditolak (`maxLoansReached`) |
| 5 | `loan_rules_test.dart` | Kembali lebih awal | Pinjam hari 0, kembali hari 3 | Terlambat 0 hari, denda Rp0 |
| 6 | `loan_rules_test.dart` | Batas tepat denda maksimal | Terlambat 20 hari vs 21 hari | Keduanya Rp20.000 |
| 7 | `loan_rules_test.dart` | Anggota punya denda belum lunas | `activeLoansCount = 1`, `unpaidFine = 3000`, `availableCopies = 2` | Pinjaman ditolak (`hasUnpaidFine`) |
| 8 | `loan_rules_test.dart` | Semua eksemplar sedang dipinjam | `activeLoansCount = 0`, `unpaidFine = 0`, `availableCopies = 0` | Pinjaman ditolak (`bookUnavailable`) |
| 9 | `fuzzy_search_test.dart` | Pencarian dengan typo 1-2 huruf | Query `"algortima"` pada `"Algoritma & Struktur Data"` | Cocok dengan skor positif |
| 10 | `fuzzy_search_test.dart` | Urutan relevansi | Query `"flutter"` pada `"Flutter Mobile"` vs `"Fluter Dasar"` | Kecocokan eksak muncul lebih atas |
| 11 | `fuzzy_search_test.dart` | Query tidak relevan | Query `"biologi"` pada `"Pemrograman Dart"` | Tidak masuk hasil |

---

## 4. Arsitektur aplikasi dan struktur data

### Skema database lokal (SQLite / `sqflite`)

```mermaid
erDiagram
    BOOKS {
        int id PK
        string title
        string author
        string isbn UK
        int total_copies
        string created_at
    }
    MEMBERS {
        int id PK
        string name
        string member_number UK
        string created_at
    }
    LOANS {
        int id PK
        int book_id FK
        int member_id FK
        string borrowed_at
        string due_date
        string returned_at
        int fine_amount
        int fine_paid
    }
    BOOKS ||--o{ LOANS : "dipinjam dalam"
    MEMBERS ||--o{ LOANS : "melakukan"
```

Catatan penting pada tabel `loans`:
- `returned_at` bernilai `NULL` selama buku masih aktif dipinjam.
- `fine_amount` menyimpan nominal denda final saat buku dikembalikan. Untuk pinjaman yang masih aktif dan melewati `due_date`, denda berjalan dihitung real-time oleh `LoanRules.calculateFine(...)`.
- `fine_paid` bertipe integer (`0` = belum lunas, `1` = sudah lunas). Jika `fine_amount == 0`, nilainya otomatis `1`.

### Peta navigasi layar (`go_router`)

```mermaid
flowchart LR
    Shell["Bottom Nav Shell"]
    Shell --> Home["/home (Dashboard)"]
    Shell --> Books["/books (Katalog Buku)"]
    Shell --> Loans["/loans (Pinjaman & Terlambat)"]
    Shell --> Members["/members (Data Anggota)"]

    Home --> NewLoan["/loans/new (Form Pinjam)"]
    Books --> BookDetail["/books/:id (Detail Buku)"]
    Books --> BookForm["/books/form (Tambah/Edit Buku + Scan Cover OCR)"]
    Books --> Scanner["/scanner (Scan ISBN)"]
    BookForm --> Scanner
    Members --> MemberDetail["/members/:id (Detail Anggota)"]
    Members --> MemberForm["/members/form (Tambah/Edit Anggota + Scan KTM OCR)"]
```

Total layar fungsional: **9 layar** (4 tab utama + 5 layar detail, form, dan scanner), memenuhi syarat minimal 4 layar dengan navigasi yang jelas dan tidak berbelit.

### Struktur folder proyek (`uas/`)

```text
lib/
├── main.dart
├── app.dart                  # Konfigurasi MaterialApp.router & tema
├── router/
│   └── app_router.dart       # Definisi route go_router
├── theme/
│   ├── app_colors.dart       # Token warna biru, mesh gradient, semantic
│   ├── app_typography.dart   # Plus Jakarta Sans & JetBrains Mono
│   └── app_theme.dart        # ThemeData Material 3 kustom
├── models/
│   ├── book.dart             # Model Book + fromMap/toMap
│   ├── member.dart           # Model Member + fromMap/toMap
│   └── loan.dart             # Model Loan + LoanDetail + fromMap/toMap
├── logic/
│   ├── loan_rules.dart       # Pure Dart business rules & LoanPolicy
│   ├── fuzzy_search.dart     # Pure Dart fuzzy search (Levenshtein + token)
│   └── reminder_formatter.dart # Format pesan pengingat keterlambatan
├── services/
│   ├── database_helper.dart  # Inisialisasi SQLite & seed data demo
│   ├── book_service.dart     # Query CRUD buku + hitung ketersediaan
│   ├── member_service.dart   # Query CRUD anggota + total denda
│   ├── loan_service.dart     # Transaksi pinjam, kembali, pelunasan denda
│   ├── ocr_service.dart      # Wrapper ML Kit Text Recognition (Cover & KTM)
│   └── share_service.dart    # Wrapper share_plus untuk tombol Ingatkan
├── providers/
│   ├── book_provider.dart
│   ├── member_provider.dart
│   └── loan_provider.dart
├── screens/
│   ├── home_screen.dart
│   ├── books_screen.dart
│   ├── book_detail_screen.dart
│   ├── book_form_screen.dart
│   ├── loans_screen.dart
│   ├── loan_form_screen.dart
│   ├── members_screen.dart
│   ├── member_detail_screen.dart
│   ├── member_form_screen.dart
│   └── isbn_scanner_screen.dart
└── widgets/
    ├── mesh_background.dart  # Canvas ambient mesh gradient biru + dot grid halus
    ├── arkhio_patterns.dart  # CustomPainter Quarter-Arc (Brand Mark, Cover Buku, Avatar, State Art)
    ├── glass_card.dart       # Container fluid glass dengan blur & border
    ├── glass_nav_bar.dart    # Floating bottom navigation bar bergaya glass
    ├── ocr_picker_sheet.dart # Bottom sheet pilih hasil scan teks OCR
    ├── status_badge.dart     # Pill status Tersedia / Dipinjam / Terlambat
    ├── state_views.dart      # EmptyStateView, LoadingStateView, ErrorStateView
    └── confirm_dialog.dart   # Dialog konfirmasi hapus / kembali / lunas
```

---

## 5. Rancangan design system

Design system Arkhio memadukan warna biru yang bersih, latar belakang mesh gradient lembut, permukaan fluid glass pada komponen utama, serta ikon datar (flat stroke icons) tanpa ilustrasi 3D. Prinsip utamanya adalah kontras yang mudah dibaca, jarak yang lega, dan hierarki informasi yang langsung terlihat pada satu pandangan.

### Palet warna (3-tone blue harmony, tanpa ungu/violet)

| Token | Hex / RGBA | Fungsi |
|---|---|---|
| `primary` | `#1D63ED` | Aksi utama, tombol primary, aksen arc |
| `cyanBright` | `#1AC6FF` | Aksen geometris Quarter-Arc dan sorotan mesh |
| `deepNavy` | `#0B1B3F` | Teks utama, chip aktif, kontras gelap pada motif |
| `primaryDark` | `#1448B8` | Pressed state tombol primary |
| `primarySoft` | `#E8F1FF` | Latar badge info, tombol tonal |
| `canvasBase` | `#F4F8FF` | Warna dasar scaffold sebelum mesh gradient & dot grid |
| `glassFill` | `rgba(255, 255, 255, 0.70)` | Permukaan kartu utama, search bar, bottom nav |
| `glassFillStrong` | `rgba(255, 255, 255, 0.88)` | Bottom sheet, modal dialog, form card agar teks tajam |
| `glassBorder` | `rgba(255, 255, 255, 0.94)` | Garis tepi 1px pada kartu glass |
| `inkSecondary` | `#475569` | Subjudul, nama penulis, label metadata |
| `inkMuted` | `#94A3B8` | Placeholder input, caption minor |
| `success` | `#059669` (bg `#ECFDF5`) | Status Tersedia, Tepat Waktu, Denda Lunas |
| `warning` | `#D97706` (bg `#FFFBEB`) | Jatuh tempo kurang dari 2 hari, stok tinggal 1 |
| `danger` | `#DC2626` (bg `#FEF2F2`) | Terlambat, Denda belum lunas, Stok habis, error form |

### Elemen geometris & pattern buatan (Quarter-Arc System)

Untuk menghindari tampilan generik, Arkhio memakai sistem bentuk datar modular bergaya Swiss/Bauhaus berbasis seperempat lingkaran (*quarter-circle arcs*) dalam harmoni `#1D63ED`, `#1AC6FF`, dan `#0B1B3F`. Semua elemen dirender langsung lewat `CustomPainter` di `lib/widgets/arkhio_patterns.dart` sehingga tajam di semua ukuran layar tanpa aset gambar berat:

- **Arkhio Brand Mark**: Grid 2x2 quarter-arc yang membentuk siluet halaman buku terbuka.
- **6 Motif Flat Modular**: *Quarter-Arc*, *Open Folio*, *Shelf Rhythm*, *Split Horizon*, *Twin Arcs*, dan *Index Tile* untuk aksen sudut Hero Card, header detail buku, dan banner.
- **Sampul Buku Generatif**: Setiap buku di katalog otomatis mendapat thumbnail sampul geometris 44x54px berdasarkan hash ISBN-nya.
- **Avatar Geometris Anggota**: Setiap anggota mendapat tile avatar 48x48px berpola arc unik berdasarkan hash NIM di belakang inisialnya.
- **Grafis State Kosong & Error**: Komposisi geometris 64x64px khusus untuk menggantikan ikon generik pada `EmptyStateView` dan `ErrorStateView`.
- **Dot Grid Halus**: Lapisan titik tipis `rgba(29, 99, 237, 0.07)` di atas mesh gradient sebagai dasar arsitektural kartu fluid glass.

### Material fluid glass dan performa

Efek `BackdropFilter` blur pada Flutter bisa memberatkan GPU jika dipasang pada puluhan item di dalam `ListView`. Agar tampilan tetap fluid glass sekaligus mulus 60fps di perangkat Android kelas menengah:
- **True Frosted Glass (`BackdropFilter` sigma 16 + `glassFill` + `1px glassBorder`)** dipakai pada elemen melayang dan fokus: Hero Summary Card di Dashboard, Floating Bottom Navigation Bar, Search Bar sticky, dan Modal Bottom Sheet.
- **Translucent Glass Surface (`glassFillStrong` + `1px glassBorder` + soft shadow `rgba(29, 99, 237, 0.06)` blur 20 offset `0, 8`)** dipakai pada kartu-kartu di dalam list panjang (daftar buku, pinjaman, anggota). Hasilnya tetap menyatu dengan mesh gradient di belakangnya tanpa drop frame saat scroll cepat.

### Tipografi

- **Font utama (UI & heading)**: `Plus Jakarta Sans` (dari `google_fonts`).
- **Font angka & kode**: `JetBrains Mono` dengan `FontFeature.tabularFigures()` untuk ISBN, NIM, nominal Rupiah, dan hitungan hari agar kolom angka selalu sejajar.

| Role | Font | Ukuran / Weight | Line height |
|---|---|---|---|
| `displayStat` | Plus Jakarta Sans | 28sp / Bold (700) | 1.15 |
| `pageTitle` | Plus Jakarta Sans | 22sp / SemiBold (600) | 1.25 |
| `sectionTitle` | Plus Jakarta Sans | 16sp / SemiBold (600) | 1.30 |
| `cardTitle` | Plus Jakarta Sans | 15sp / SemiBold (600) | 1.35 |
| `body` | Plus Jakarta Sans | 14sp / Regular (400) | 1.45 |
| `caption` | Plus Jakarta Sans | 12sp / Medium (500) | 1.35 |
| `monoData` | JetBrains Mono | 12sp / Medium (500) | 1.30 |

### Ikonografi

- Menggunakan paket **Lucide Icons** (`lucide_icons_flutter`) bergaya flat line art dengan ketebalan stroke konsisten.
- Tidak memakai ikon 3D, tidak memakai ilustrasi AI bergaya glossy, dan tidak memakai emoji di komponen UI.
- Ukuran standar: `20px` untuk navigasi & tombol aksi, `18px` untuk prefix input & metadata kartu, `32px` dalam lingkaran `primarySoft` untuk empty state.

### Spacing, radius, dan sentuhan

- Padding horizontal layar: `20px`.
- Jarak antar kartu list: `12px`.
- Padding dalam kartu: `16px`.
- Skala radius: `12px` (input & tombol kecil), `16px` (kartu list & tombol utama), `24px` (hero card, bottom sheet, floating nav bar), `999px` (badge & filter chip).
- Tinggi minimum target sentuh (tap target): `48px` untuk tombol, item navigasi, dan aksi ikon.
- Mikro-interaksi: animasi tekan halus (`scale 0.98`, durasi `120ms`) pada kartu yang bisa diketuk, serta transisi tab yang tenang tanpa efek memantul berlebihan.

### Gaya bahasa antarmuka (copywriting humanizer)

Bahasa Indonesia menjadi bahasa utama, dicampur istilah Inggris singkat yang lazim dipakai di aplikasi mobile dan lingkungan kampus TI.

- **Tombol memakai kata kerja + objek yang jelas**: `Pinjam Buku`, `Tambah Buku`, `Kembalikan`, `Lunasi Denda`, `Ingatkan`, `Scan ISBN`, `Scan Cover`, `Scan KTM`, `Simpan Perubahan`.
- **Label singkat dan langsung**: `Tersedia 3/4`, `Terlambat 3 hari`, `Denda Rp3.000`, `Jatuh tempo 14 Des`.
- **Pesan validasi & aturan bisnis yang spesifik** (menyebutkan fakta, bukan kalimat generik):
  - Kuota penuh: `"Budi sudah meminjam 3 buku aktif. Kembalikan 1 buku dulu sebelum meminjam lagi."`
  - Ada denda: `"Budi masih punya denda Rp3.000 belum lunas. Lunasi dulu di halaman Anggota."`
  - Stok habis: `"Semua eksemplar buku ini sedang dipinjam (0/2 tersedia)."`
  - Empty state buku: `"Belum ada buku di rak"` dengan subteks `"Tambah buku pertama, scan barcode ISBN, atau scan teks cover."` dan tombol `Tambah Buku`.

---

## 6. Rancangan layar utama

1. **Dashboard (`HomeScreen`)**
   - Header ringan (`Arkhio`) dengan tanggal hari ini dan tombol cepat `Pinjam Buku`.
   - Hero Glass Card menampilkan 3 metrik utama: Total Buku Tersedia, Pinjaman Aktif, dan Pinjaman Terlambat (warna merah jika > 0).
   - Seksi `Perlu Perhatian`: daftar ringkas pinjaman yang sudah terlambat beserta nominal dendanya, lengkap dengan tombol `Ingatkan` dan `Kembalikan`.
   - Seksi `Aktivitas Terbaru`: 3 transaksi peminjaman/pengembalian terakhir.

2. **Katalog Buku (`BooksScreen`)**
   - Search bar glass (mendukung Fuzzy Search) di bagian atas dengan tombol `Scan ISBN` di sisi kanan.
   - Barisan filter chip (`Semua`, `Tersedia`, `Dipinjam Semua`).
   - Daftar kartu buku menampilkan judul, penulis, ISBN (font mono), dan pill status ketersediaan (`3/4 Tersedia` atau `Habis`).
   - Floating Action Button biru (`Tambah Buku`) untuk membuka form tambah buku (yang juga memiliki tombol `Scan ISBN` dan `Scan Cover` OCR).

3. **Pinjaman & Terlambat (`LoansScreen`)**
   - Segmented control glass di atas: `Aktif`, `Terlambat`, dan `Selesai`.
   - Kartu pinjaman menampilkan judul buku, nama & NIM peminjam, tanggal pinjam, jatuh tempo, dan status (sisa hari atau jumlah hari terlambat + denda).
   - Aksi langsung di kartu: tombol `Kembalikan` pada pinjaman aktif, tombol `Ingatkan` pada pinjaman terlambat, dan tombol `Lunasi Denda` jika ada denda yang belum dibayar.
   - Tombol `Pinjam Buku` untuk membuat transaksi baru.

4. **Data Anggota (`MembersScreen`)**
   - Search bar (mendukung Fuzzy Search) berdasarkan nama atau NIM.
   - Kartu anggota menampilkan avatar inisial datar (warna biru lembut), nama, NIM (font mono), jumlah pinjaman aktif (`2/3 buku`), dan indikator denda jika ada (`Denda Rp3.000`).
   - Ketuk kartu untuk masuk ke Detail Anggota (edit, hapus, lihat pinjaman aktif, dan tombol lunasi denda). Form tambah/edit anggota menyediakan tombol `Scan KTM` (OCR) untuk ekstraksi cepat nama dan NIM.

---

## 7. Daftar paket Flutter yang direncanakan

| Paket | Kegunaan |
|---|---|
| `flutter_riverpod` | State management reaktif |
| `go_router` | Navigasi deklaratif & bottom nav shell |
| `sqflite` + `path` | Database SQLite lokal di perangkat |
| `google_fonts` | Font Plus Jakarta Sans & JetBrains Mono |
| `lucide_icons_flutter` | Ikon datar (flat vector icons) |
| `intl` | Format tanggal Indonesia dan mata uang Rupiah |
| `mobile_scanner` | Fitur bonus scan barcode ISBN |
| `google_mlkit_text_recognition` + `image_picker` | Fitur tambahan Scan Teks (OCR) on-device untuk cover buku & KTM |
| `share_plus` | Fitur tambahan tombol Ingatkan keterlambatan via WhatsApp/Share |

---

## 8. Rencana tahap pengerjaan

1. Inisialisasi proyek Flutter **Arkhio** di folder `uas/`, setup paket, izin kamera Android/iOS, strict lints, dan struktur folder.
2. Implementasi layer data dan logika: model (`Book`, `Member`, `Loan`), pure Dart `LoanRules`, `FuzzySearch`, `ReminderFormatter`, unit test (`flutter test`), dan layanan `sqflite`.
3. Implementasi Design System: `AppColors`, `AppTypography`, `AppTheme`, `MeshBackground`, `GlassCard`, `GlassNavBar`, `StatusBadge`, dan `StateViews`.
4. Implementasi seluruh layar CRUD (Dashboard, Buku, Pinjaman & Terlambat, Anggota) beserta validasi form dan state loading/empty/error.
5. Integrasi fitur bonus & tambahan: `mobile_scanner` (ISBN), `google_mlkit_text_recognition` (Scan Cover & Scan KTM), Fuzzy Search, dan tombol `Ingatkan` (`share_plus`).
6. Verifikasi akhir: `flutter test`, `flutter analyze`, uji coba di simulator/emulator, build APK release, dan penyusunan `README.md`.
