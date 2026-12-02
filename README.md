# Caqu — Catatan Saku

Pelacak pengeluaran pribadi yang offline untuk Android. Semua data tersimpan di database SQLite
lokal dan aplikasi dikunci dengan PIN 4 digit. Aplikasi ini offline secara default; satu-satunya
penggunaan jaringan adalah scan struk opsional, yang mati kecuali `CAQU_API_BASE_URL` diberikan
saat build.

Laporan bulanan juga memberi peringkat kategori mana yang paling masuk akal untuk dihemat, memakai
metode **SAW** (_Simple Additive Weighting_) dengan bobot dari kuesioner. Hasilnya bisa diperiksa:
layar Prioritas Hemat menampilkan bobot, nilai asli, nilai ternormalisasi, dan skor `V`.

Dibangun sebagai tugas coursework: aplikasi CRUD plus perankingan SAW. Rasional desain, keputusan
database, dan riwayat task ada di [`docs/`](docs); file ini berisi yang Anda butuhkan agar bisa
build dan jalan.

## Prasyarat

| Tool                  | Versi                                  | Catatan                               |
| --------------------- | -------------------------------------- | ------------------------------------- |
| Flutter               | 3.47.5 (stable)                        | `flutter --version` harus sama persis |
| Dart                  | 3.13.4                                 | Bawaan Flutter di atas                |
| JDK                   | 23.0.2                                 | `C:/Program Files/Java/jdk-23.0.2`    |
| Android SDK           | compileSdk 36, minSdk 24, targetSdk 36 |                                       |
| Android Gradle Plugin | 9.1.0                                  | Butuh Gradle 9.x                      |
| Gradle                | 9.3.1                                  | Via wrapper; jangan instal terpisah   |
| Emulator              | `Pixel_3a_XL_API_35`                   | 1080x2160 pada 400 dpi = 432x864 dp   |

Arahkan Flutter ke JDK secara eksplisit:

```bash
flutter config --jdk-dir "C:/Program Files/Java/jdk-23.0.2"
```

Jangan arahkan ke JBR bawaan Android Studio. Instalasi 2026.1.4 meninggalkan
`C:/Program Files/Android/Android Studio/` yang hanya berisi `jbr/` sebagian; salinan lengkapnya
ada di path sementara `Android Studio1/jbr` dan akan dipindah dari bawah config tersebut.

## Tiga perintah yang meng-gate setiap perubahan

```bash
dart format --line-length 90 .   # formatting tidak otomatis
flutter analyze                  # harus nol issue
flutter test                     # harus hijau
```

Jalankan dengan urutan itu. `flutter analyze` menangkap kesalahan yang paling penting di sini —
aturan layer di [`AGENTS.md`](AGENTS.md) tidak ditegakkan oleh apa pun selain analyzer dan review.

## Tata letak

```
lib/design/        token: warna, text style, spacing, tema. Tanpa kode fitur.
lib/core/db/       AppDatabase, seed data, database providers
lib/core/utils/    format mata uang dan tanggal, versi aplikasi
lib/features/<f>/  satu folder per fitur, masing-masing terbagi domain/ data/ presentation/
lib/widgets/       komponen bersama. Tidak boleh import apa pun dari features/
test/              mencerminkan lib/. support/ berisi setup tes bersama.
docs/              PRD, DESIGN, DATABASE, ARCHITECTURE, LAPORAN, features/, fixes/, tasks/
```

`domain/` adalah Dart murni — tanpa `package:flutter`, tanpa `package:sqflite`. Itulah yang membuat
aturan bisnis bisa di-unit-test tanpa widget tree atau database. `data/` mengimplementasikan
interface yang dideklarasikan `domain/`. `presentation/` berisi provider Riverpod dan layar.

## Menjalankannya

```bash
flutter pub get
flutter devices                 # apakah ada Android device terdaftar?

flutter emulators --launch Pixel_3a_XL_API_35   # jika tidak ada
flutter run
```

PIN bersifat opsional: peluncuran pertama langsung membuka aplikasi, dan PIN 4 digit dapat
diaktifkan dari Profil. Database men-seed 11 kategori dan satu dompet "Dompet Utama", tanpa
transaksi. Karena saldo dompet dihitung dari transaksi dan tidak ada saldo awal, pada pemasangan
kosong Anda harus mencatat satu pemasukan terlebih dahulu sebelum dapat menyimpan pengeluaran;
tanpa itu, form menampilkan "Tidak ada dompet dengan saldo cukup." Data contoh untuk demo
diaktifkan dengan `flutter run --dart-define=CAQU_DEMO_DATA=true`; build demo berisi 90 transaksi
selama tiga bulan, sedangkan pemasangan lama (sebelum T35) mungkin masih berisi transaksi contoh
lama dan dapat dibersihkan dengan "Hapus Semua Data" — lihat seksi Keterbatasan di
[`docs/LAPORAN.md`](docs/LAPORAN.md).

## Scan struk opsional (API lokal)

Aksi "Scan Struk" di form pengeluaran memotret struk dan meminta backend `caqu-api` untuk
membacanya. Backend tersebut ada di repositori tetangga `caqu-api`.

1. Jalankan backend agar emulator bisa menjangkaunya:

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

`--host=0.0.0.0` penting: serve bawaan hanya mengikat loopback. Pastikan
`GET /api/v1/health` mengembalikan `{"status":"ok"}` sebelum lanjut.

2. Luncurkan emulator dan jalankan aplikasi dengan menunjuk ke API lokal:

```bash
flutter emulators --launch Pixel_3a_XL_API_35
flutter run --profile --dart-define=CAQU_API_BASE_URL=http://10.0.2.2:8000
```

Tiga hal yang harus benar:

- `10.0.2.2` adalah alias emulator untuk localhost laptop. HP nyata tidak bisa memakainya —
  gunakan IP LAN laptop sebagai gantinya, dalam Wi-Fi yang sama.
- Base URL tidak membawa akhiran `/api/v1` dan tanpa trailing slash; aplikasi menambahkan
  path endpoint-nya sendiri.
- Build tanpa define tersebut berperilaku persis seperti v1: aksi scan tetap nonaktif.

HTTP polos diizinkan untuk build debug saja, via
`android/app/src/debug/AndroidManifest.xml`. Produksi harus HTTPS.

## Build

```bash
flutter build apk --debug        # build/app/outputs/flutter-apk/app-debug.apk
```

Build debug berukuran ~190 MB karena membawa semua ABI. Itu wajar, bukan bug packaging.

## Rilis

Build debug hanya untuk pengembangan. Untuk tester, pakai release APK; untuk Play Store, pakai
Android App Bundle (AAB).

```bash
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release  # build/app/outputs/bundle/release/app-release.aab
```

Jalankan `flutter analyze` dan `flutter test` sebelum build rilis. Naikkan `version` di
`pubspec.yaml` untuk setiap build yang dibagikan, misalnya `1.0.0+2`; angka setelah `+` adalah
versionCode dan harus selalu naik.

### Signing

Build release memakai upload key dari:

- `android/app/upload-keystore.jks`
- `android/key.properties` (berisi password; gitignored)

Keduanya tidak boleh di-commit atau dibagikan. Backup keduanya di luar repository. Tanpa file
tersebut, APK/AAB tidak bisa ditandatangani ulang dengan identitas yang sama. Jangan menyalin
password ke README, issue, atau chat.

### Play Store

1. Upload AAB ke Play Console.
2. Lengkapi privacy policy dan Data safety. Aplikasi menyimpan data secara lokal; jika scan struk
   diaktifkan, deklarasikan juga pengiriman foto ke API.
3. Akun personal yang dibuat setelah 13 November 2023 harus menjalankan closed testing dengan
   minimal 12 tester yang opt-in terus-menerus selama 14 hari sebelum mengajukan production access.
4. Play App Signing menandatangani ulang AAB dengan app signing key Google. Tester yang memasang
   APK sideload perlu uninstall dulu sebelum memasang versi dari Play Store.

APK yang dibagikan langsung memakai upload key. Jika tester sebelumnya memasang build debug, mereka
juga harus uninstall dulu karena tanda tangannya berbeda. Build APK release tanpa
`CAQU_API_BASE_URL` tetap mematikan fitur scan struk.

## Pengaturan khusus mesin

Tiga hal di `android/` akan merusak build jika "dibersihkan". Semuanya disengaja.

- **`ndkVersion = "28.0.13004108"`** di-pin di `android/app/build.gradle.kts`. `flutter.ndkVersion`
  milik Flutter me-resolve ke 28.2.13676358, yang tidak ditawarkan `android sdk list` lokal,
  sehingga AGP tidak bisa menyediakannya dan konfigurasi gagal total. Build mencetak warning
  bahwa dua plugin meminta 28.2; itu hanya warning, dan build selesai.
- **`kotlin.incremental=false`** di `android/gradle.properties`. Pub cache ada di `C:` dan proyek
  ini ada di `D:`; compiler incremental Kotlin menyimpan relative path dan mati dengan error "this
  and base files have different roots".
- **`path_provider` sengaja bukan dependensi.** Tidak ada yang memakainya, dan ia menyeret
  `path_provider_android` → `jni` → native build CMake, yang menjadi alasan NDK dibutuhkan.
  Menambahkannya kembali menghidupkan ketiga masalah di atas.

## Tes

```bash
flutter test                                        # 324 tes
flutter test test/data/                             # sqflite_common_ffi, SQL asli
flutter test test/saw_calculator_test.dart          # normalisasi dan perankingan SAW
flutter test test/widget/create_transaction_flow_test.dart   # satu alur end-to-end
```

`test/support/in_memory_db.dart` adalah setup FFI bersama. Widget test memakai
`databaseFactoryFfiNoIsolate` di dalam `tester.runAsync` — factory yang berbasis isolate
men-deadlock fake clock yang digerakkan `pump`.

## Keterbatasan

Tidak ada pemulihan PIN. PIN yang terlupa berarti menghapus data aplikasi dan kehilangan seluruh
riwayat. Dua keterbatasan lainnya ada di [`docs/LAPORAN.md`](docs/LAPORAN.md) §5.2.
