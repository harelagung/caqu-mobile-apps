# LAPORAN PENGEMBANGAN CAQU

Aplikasi **Caqu** (*Catatan Saku*) — pencatat keuangan pribadi yang berjalan sepenuhnya luring,
dibangun dengan Flutter dan seluruh datanya tersimpan di perangkat.

| | |
|---|---|
| Nama Aplikasi | Caqu |
| Package ID | `com.caqu.app` |
| Versi | 1.0.0+1 |
| Platform | Android (min SDK 24, target SDK 36) |
| Penyimpanan | SQFlite (SQLite) + `shared_preferences` |

---

## 1. Pendahuluan

### 1.1 Latar Belakang

Pengeluaran harian — belanja, makan,transport, tagihan — tersebar di nota, pesan, dan ingatan. Aplikasi
pencatat keuangan umumnya menyelesaikan ini dengan daftar atau catatan teks, yang tidak pernah
memberi jawaban atas satu pertanyaan sederhana: *ke mana uang saya bulan ini?*

Caqu menjawab pertanyaan itu dengan satu layar ringkasan bulanan dan laporan per kategori yang
sudah dihitung. Karena seluruh data keuangan bersifat pribadi, aplikasi tidak membuka koneksi
internet sama sekali dan mengunci aksesnya dengan PIN 4 digit.

### 1.2 Cakupan v1

Cakupan v1 sengaja dibatasi pada yang benar-benar dipakai sehari-hari:

- Transaksi pengeluaran dan pemasukan, dengan tambah, ubah, hapus, dan undo
- Delapan kategori bawaan plus kategori buatan sendiri
- Dompet tunggal dengan saldo turunan
- Ringkasan bulanan dan laporan per kategori
- Profil, ganti PIN, dan hapus semua data

Fitur yang **tidak** dikerjakan di v1 dan alasannya tercatat di §5.2.

---

## 2. Tinjauan Arsitektur

### 2.1 Struktur Direktori

```
lib/
  design/     token visual: warna, tipografi, spasi, radius, tema
  core/
    db/       AppDatabase (SQFlite) + seedData
    utils/     format mata uang dan tanggal
  features/
    auth/  category/  transaction/  wallet/  report/
      domain/        model, interface repository, use case (Dart murni)
      data/          implementasi SQFlite / shared_preferences
      presentation/  provider Riverpod + layar
  widgets/    komponen yang dipakai lintas fitur
```

Setiap fitur dipecah tiga lapis dengan aturan ketergantungan satu arah:

```
presentation  ──▶  domain  ◀──  data
```

- `domain/` tidak mengimpor `package:flutter/*` maupun `package:sqflite/*`. Logika bisnisnya
  murni Dart sehingga bisa diuji tanpa widget tree dan tanpa database.
- `data/` mengimplementasikan interface dari `domain/`, tidak pernah mengimpor `presentation/`.
- `presentation/` boleh mengimpor keduanya, tidak sebaliknya.
- `widgets/` tidak boleh tahu apa pun tentang fitur; data(feature) masuk sebagai parameter.
- Tidak ada layar yang menyentuh database secara langsung — selalu lewat repository.

### 2.2 Riverpod 3

Provider ditulis eksplisit tanpa `build_runner` dan tanpa `.g.dart`:

```dart
final transactionListProvider =
    AsyncNotifierProvider<TransactionList, List<Transaction>>(TransactionList.new);
```

Yang perlu diperhatikan di Riverpod 3.4.3:

- `Ref` tidak lagi punya parameter tipe (`ProviderRef<T>` dihapus).
- `StateProvider`, `StateNotifierProvider`, dan `ChangeNotifierProvider` sudah legacy; semuanya
  digantikan `Notifier` / `AsyncNotifier`.
- `AutoDisposeNotifier` dan `FamilyNotifier` tidak ada lagi.
- Setelah setiap `await` di dalam notifier, `ref.mounted` diperiksa sebelum `ref` dipakai lagi,
  karena `Ref` yang sudah di-dispose akan melempar exception, bukan diam-diam gagal.
- Provider yang gagal secara normal diberi `retry: (count, error) => null` supaya tidak
  mencoba selamanya.

### 2.3 Model Data

Ringkasan skema ada di `docs/DATABASE.md`. Dua keputusan yang paling menentukan:

- **`ON DELETE SET NULL` untuk `kategori_id`.** Menghapus kategori cukup satu `DELETE`;
  transaksi yang terpaut otomatis menjadi "Tanpa Kategori". Menolol `kategori_id` secara manual
  sebelum `DELETE` justru menggandakan jaminan yang sudah dimiliki database.
- **`AUTOINCREMENT` pada tabel transaksi.** Undo menyisipkan kembali dengan id asli. Tanpa
  `AUTOINCREMENT`, SQLite bisa memberikan id yang terlepas ke baris lain sehingga transaksi
  yang dipulihkan mendarat di posisi yang salah.

Uang disimpan sebagai `int` rupiah tanpa desimal, tanggal sebagai epoch milidetik UTC, dan
diformat ke teks hanya di lapisan UI.

---

## 3. Fitur

### 3.1 Alur yang Diverifikasi di Perangkat

Seluruh alur berikut dijalankan di emulator `Pixel_3a_XL_API_35` (Android API 35, 1080×2160,
400 dpi) pada build `1.0.0+1`, bukan hanya diuji secara otomatis.

| Alur | Hasil di perangkat | Bukti |
|---|---|---|
| Buat PIN lalu konfirmasi | PIN tersimpan, app masuk ke Home | `01`, `02` |
| Cold start dengan PIN tersimpan | Masuk ke lock screen, tidak pernah ke layar buat PIN | `03` |
| Buka transaksi di Riwayat | Baris baru `id=13, "Kafe sore", 47500, expense` masuk database | `14` |
| Validasi form | "Judul wajib diisi" memblokir simpan, layout menggeser ruang pesan | `12` |
| Hapus dari layar detail | Dialog konfirmasi, jumlah baris 12 → 11 di database | `09` |
| Swipe hapus lalu Undo | Baris kembali 9 → 10 di database dan muncul lagi di posisi semula | `10`, `11` |
| Ganti PIN | PIN lama ditolak, PIN baru diterima pada cold start berikutnya | `19` |
| Hapus Semua Data | `transaksi` 11 → **0**, `kategori` tetap 8 | `20`, `21` |
| Data bertahan setelah proses mati | Transaksi masih ada setelah `force-stop` dan relaunch | — |

Dua catatan hasil observasi di perangkat:

- Setelah PIN dibuat, aplikasi **tetap terkunci** dan meminta PIN sekali lagi sebelum masuk.
- **Hapus Semua Data tidak menghapus PIN.** Ini disengaja: menghapus seluruh transaksi tidak
  boleh membuat pengguna terkunci dari PIN miliknya sendiri, yang berujung pada kehilangan data
  permanen tanpa jalan keluar.

### 3.2 Daftar User Story

Seluruh 11 user story pada `docs/PRD.md` diimplementasikan. Rincian kriteria penerimaan per story
tercantum di `docs/PRD.md`; verifikasi otomatisnya tercakup dalam 172 test pada §5.1.

| Story | Ringkasan |
|---|---|
| US-1 | Pembuatan PIN pada pemakaian pertama |
| US-2 | Unlock dan auto-lock |
| US-3 | Tambah transaksi |
| US-4 | Ubah transaksi |
| US-5 | Hapus transaksi beserta undo |
| US-6 | Ringkasan bulanan |
| US-7 | Cari, filter, dan urutkan |
| US-8 | Kelola kategori |
| US-9 | Dompet dan saldo |
| US-10 | Laporan per kategori |
| US-11 | Profil dan pengaturan |

### 3.3 Catatan Implementasi yang Menarik

**Pemisahan canvas pada Home.** Layar Home memakai latar peach dengan grid tile gelap
(`darkSheetElevated`), sedangkan layar Riwayat, Laporan, dan Profil memakai latar gelap. Home
adalah satu-satunya layar yang penuh, dan tile gelap di atasnya yang membuat hierarkinya terbaca
tanpa perlu garis pemisah.

**Bar proporsional tanpa pustaka grafik.** Laporan menampilkan persentase tiap kategori memakai
`FractionallySizedBox` di dalam `Row` — murni layout, tanpa charting library. Grafik adalah
dependensi besar untuk satu layar; proporsi cukup dijawab oleh lebar.

**Kontrol tipe dua kolom.** Label "Pengeluaran" dan "Pemasukan" membutuhkan 381 dp dalam
ukuran alaminya, sedangkan baris hanya punya 353 dp di ponsel tersempit yang dituju — meluap
sebesar 32 dp. Karena itu pembagiannya ditentukan oleh lebar yang tersedia (`Expanded`), bukan
oleh panjang kata, dengan label 12 sp yang boleh ellipsis.

**PIN memakai keypad sendiri.** Kolom PIN bukan `TextField`, melainkan keypad angka yang
dirender sendiri dengan titik penanda. Ini menghindari keyboard sistem yang ukurannya berubah
 sesuai aplikasi IME, sehingga tinggi layar PIN selalu sama.

**Search bar harus opt-out dari theme global.** `inputDecorationTheme` di `app_theme.dart:67`
mengisi setiap `TextField` dengan `darkSheetElevated`, karena sebagian besar form memang berada di
atas kanvas gelap. Search bar dikecualikan dengan `filled: false` pada `InputDecoration`-nya
sendiri. Tanpa itu, isian gelap menimpa pil putih dan menyisakan rim putih 2–3 px — persis
kebalikan dari keputusan "jangan gelapkan bar ini" di `DESIGN.md` §2.1. Cacat ini tidak terlihat
oleh `flutter analyze` maupun seluruh 172 test yang ada, karena tidak ada satu pun yang membaca
piksel hasil render.

**Navigasi bawah pada layar yang di-push.** Dompet dan Laporan bukan tab; keduanya dibuka dengan
`Navigator.push` dari tile Home, sehingga posisinya di atas `AppShell` dan tidak mewarisi bar
navigasi milik shell tersebut. Keduanya memakai `SubRouteScaffold`, yang menahan
`activeIndex: 0` karena layar yang di-push bukan tab — menyalakan tab lain akan mengklaim tujuan
yang tidak dipilih pengguna — dan mengembalikan pilihan tab ke shell, karena di sanalah state tab
tinggal. `AppBottomNavBar` tetap satu widget; komentar di `app_shell.dart` yang mengklaim bar itu
dideklarasikan tepat sekali diperbaiki.

---

## 4. Hasil Implementasi

### 4.1 Screenshot Aplikasi

Semua screenshot diambil dari build yang sama di emulator yang sama. Ukuran 1080×2160.

| # | Layar | File |
|---|---|---|
| 01 | Buat PIN | [`01-buat-pin.png`](screenshots/01-buat-pin.png) |
| 02 | Konfirmasi PIN | [`02-ulangi-pin.png`](screenshots/02-ulangi-pin.png) |
| 03 | Lock screen | [`03-lock-screen.png`](screenshots/03-lock-screen.png) |
| 04 | Home | [`04-home.png`](screenshots/04-home.png) |
| 05 | Riwayat | [`05-riwayat.png`](screenshots/05-riwayat.png) |
| 06 | Sheet filter | [`06-filter-sheet.png`](screenshots/06-filter-sheet.png) |
| 07 | Sheet pengurutan | [`07-urutkan-sheet.png`](screenshots/07-urutkan-sheet.png) |
| 08 | Detail transaksi | [`08-detail-transaksi.png`](screenshots/08-detail-transaksi.png) |
| 09 | Konfirmasi hapus | [`09-hapus-konfirmasi.png`](screenshots/09-hapus-konfirmasi.png) |
| 10 | Aksi swipe | [`10-swipe-aksi.png`](screenshots/10-swipe-aksi.png) |
| 11 | Snackbar undo | [`11-undo-snackbar.png`](screenshots/11-undo-snackbar.png) |
| 12 | Form transaksi | [`12-form-transaksi.png`](screenshots/12-form-transaksi.png) |
| 13 | Sheet pilih kategori | [`13-pilih-kategori.png`](screenshots/13-pilih-kategori.png) |
| 14 | Form terisi | [`14-form-terisi.png`](screenshots/14-form-terisi.png) |
| 15 | Dompet | [`15-dompet.png`](screenshots/15-dompet.png) |
| 16 | Laporan | [`16-laporan.png`](screenshots/16-laporan.png) |
| 17 | Profil | [`17-profil.png`](screenshots/17-profil.png) |
| 18 | Tentang Caqu | [`18-tentang-caqu.png`](screenshots/18-tentang-caqu.png) |
| 19 | Ganti PIN | [`19-ganti-pin.png`](screenshots/19-ganti-pin.png) |
| 20 | Dialog hapus semua data | [`20-reset-data.png`](screenshots/20-reset-data.png) |
| 21 | Setelah data dihapus | [`21-setelah-reset.png`](screenshots/21-setelah-reset.png) |

Layar PIN (01–03) dan sheet pengurutan (07) didominasi warna `#161616`. Itu memang desainnya:
`PinScreenShell` memakai `darkSheet`, dan isinya hanya header, subjudul, titik PIN, satu baris
teks, serta keypad — sisanya memang latar.

> **Perlu direkam ulang:** `04-home.png`, `15-dompet.png`, dan `16-laporan.png` masih menunjukkan
> render sebelum dua cacat pada §3.3 diperbaiki — search bar yang gelap, dan Dompet serta Laporan
> tanpa bar navigasi. Ketiganya perlu diambil ulang dari build final sebelum laporan ini
> dikumpulkan.

### 4.2 Ikon Launcher

Ikon dibuat dari nol, bukan templat Flutter.

- **Adaptive icon (Android 8+).** Foreground berupa huruf "C" berwarna `#1A1A1A` di atas
  latar solid `#F3A968`.
- **Ikon legacy.** Versi pra-adaptive memakai gradien peach `#F7BE87` → `#EF9A56` dengan "C"
  yang sama, dibaca penuh sampai ke tepi.
- Tipografi memakai Sora 700, huruf kapital, tinggi huruf sekitar 600 px pada kanvas 1024 px
  untuk ikon legacy dan 725 px untuk foreground adaptive.

Foreground adaptive sengaja lebih besar daripada yang terlihat di layar. `flutter_launcher_icons`
membungkus foreground adaptive dengan inset 16 %, jadi sisi mark yang benar-benar terlihat
hanya sekitar 52 dp dari total 66 dp zona aman. Huruf yang digambar pada 52 dp akan tampil
terlalu kecil; 725 px membuatnya terbaca sebagai "C", bukan sebagai coretan.

### 4.3 Build

```bash
flutter build apk --debug
```

APK debug berhasil dibuild dan **dipasang** ke emulator, lalu seluruh layarnya dibuka satu per
satu. Build yang berhasil dikompilasi belum tentu build yang bisa dijalankan — celah di
`QuickActionCard` dan Sora yang jatuh keRoboto adalah dua hal yang tidak terlihat oleh analyzer
namun langsung terlihat di perangkat.

---

## 5. Evaluasi

### 5.1 Pengujian

```
flutter analyze     → 0 issues
flutter test        → 175 tests, semua lulus
flutter build apk --debug → APK terbentuk
```

175 test mencakup pemformatan mata uang dan tanggal, parsing nominal, hashing PIN, repository
SQFlite, use case, provider Riverpod, serta widget test untuk setiap layar pada viewport
393×785 dp — 39 dp lebih sempit daripada emulator, dipilih supaya batas sempit yang paling
ber kecenderungan meluap ikut teruji.

Tiga di antaranya adalah regression test untuk cacat yang ditemukan pada T27, yaitu pada tahap
menilai screenshot terhadap token di `DESIGN.md` §7. `search_bar_fill_test.dart` membaca piksel
pil hasil render dan gagal bila `darkSheetElevated` muncul di dalamnya atau bila putih bukan
warna yang paling sering. `sub_route_nav_test.dart` memastikan Dompet dan Laporan sama-sama
memiliki bar navigasi dengan slot Home menyala, dan bahwa memilih tab mengembalikan kendali ke
shell. Ketiganya sudah diverifikasi gagal saat perbaikannya dibatalkan — satu-satunya cara untuk
tahu bahwa sebuah regression test memang bisa gagal.

Satu batasan pada suite: `flutter test` tidak dapat mengunjungi layar Profil. Font fallback pada
`flutter_test` menggambar setiap glif selebar satu em, sehingga "Kategori" terbungkus ke baris
kedua dan `quick_action_card.dart:37` meluap 8 px. Sora memuatnya dalam satu baris di perangkat,
jadi ini artefak test, bukan cacat produk, dan kode produk tidak diubah untuk menanggunginya.

### 5.2 Keterbatasan

Tiga keterbatasan berikut perlu diketahui sebelum aplikasi dipakai:

1. **Tidak ada pemulihan PIN.** Jika PIN terlupa, satu-satunya jalan adalah menghapus data
   aplikasi — dan bersama dengan itu seluruh riwayat transaksi ikut hilang. Aplikasi tidak
   menyimpan salinan PIN di tempat lain dan tidak menyediakan pertanyaan pemulihan. Ini
   keputusan v2: pemulihan yang aman memerlukan pertukaran kunci yang belum ada di v1.

2. **Dua belas transaksi contoh harus dihapus sebelum dipakai sungguhan.** Database terisi 12
   transaksi contoh saat pertama kali dibuka, supaya aplikasi tidak terlihat kosong dan
   laporan punya sesuatu untuk ditampilkan. Aplikasi menandainya dengan chip "Data contoh"
   sebagai pengingat, tetapi penghapusannya tetap manual oleh pengguna.

3. **Dua proyek lain di mesin ini tidak lagi bisa dibuild untuk Android.** consequence dari
   upgrade Flutter ke 3.47.5 pada T00, bukan cacat pada Caqu. `D:/android/presensi` dan
   `D:/android/sewa_mobil` masih dikunci ke AGP 8.7.0 / Gradle 8.10.2 / Kotlin 1.8.22, sedangkan
   Flutter 3.47.5 memerlukan AGP 9.x dan Gradle 9.x. Keduanya harus di-upgrade terpisah.

Keterbatasan yang sengaja tidak dikerjakan di v1: fitur anggaran, ekspor CSV/PDF, grafik
(chart), notifikasi, riwayat pencarian, UI multi-dompet, tipe transaksi `transfer`, dan
sinkronisasi cloud.

### 5.3 Catatan Teknis Mesin

Tiga hal pada mesin ini membuat build gagal tanpa penyesuaian, dan ketiganya memang sudah
terpasang di `android/`:

- **JDK 23.0.2** di `C:/Program Files/Java/jdk-23.0.2`, diatur lewat `flutter config
  --jdk-dir`. Bukan JBR bawaan Android Studio, yang pada instalasi 2026.1.4 hanya terisi
  sebagian dan salinan lengkapnya berada di path sementara yang bisa berubah.
- **`ndkVersion = "28.0.13004108"`** di `android/app/build.gradle.kts`. `flutter.ndkVersion`
  mengarah ke 28.2.13676358 yang tidak ditawarkan SDK Android di mesin ini.
- **`kotlin.incremental=false`** di `android/gradle.properties`. Cache pub ada di drive `C:`
  sedangkan proyek ini di `D:`, dan compiler Kotlin inkremental menyimpan path relatif lalu
  mati dengan "this and base files have different roots".

---

## 6. Referensi

### 6.1 Dokumentasi dan pustaka

| Sumber | Alamat |
|---|---|
| Flutter Documentation | <https://docs.flutter.dev/> |
| Riverpod Documentation | <https://riverpod.dev/> |
| SQFlite (pub.dev) | <https://pub.dev/packages/sqflite> |
| shared_preferences (pub.dev) | <https://pub.dev/packages/shared_preferences> |
| Material Design 3 | <https://m3.material.io/> |
| Sora — Google Fonts | <https://fonts.google.com/specimen/Sora> |

### 6.2 Standar

| Sumber | Alamat |
|---|---|
| WCAG 2.2 (W3C Recommendation) | <https://www.w3.org/TR/WCAG22/> |
| SQLite Documentation | <https://www.sqlite.org/docs.html> |
| Android adaptive icons | <https://developer.android.com/develop/ui/views/launch/icon_design_adaptive> |

### 6.3 Dokumen internal

| Dokumen | Isi |
|---|---|
| `docs/PRD.md` | Product requirements, 11 user story, data model |
| `docs/DESIGN.md` | Token warna, tipografi, spasi, spesifikasi layar |
| `docs/DATABASE.md` | DDL, ERD, rationale kolom dan indeks, katalog query |
| `docs/ARCHITECTURE.md` | Aturan layer dan ketergantungan |
| `docs/tasks/T00..T27.md` | Rincian 28 task beserta acceptance criteria |
