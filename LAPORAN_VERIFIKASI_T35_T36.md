# Laporan Verifikasi T35 dan T36

## 1. Lingkungan dan perintah

**Status: LULUS**

```text
$ git rev-parse --short HEAD ; git status --short
62efa6d
 M AGENTS.md
 M PROGRESS.md
 M README.md
 M docs/ARCHITECTURE.md
 M docs/DATABASE.md
 M docs/LAPORAN.md
 M docs/PRD.md
 M docs/features/saw/README.md
 M docs/tasks/T34.md
 M lib/core/db/app_database.dart
 M lib/core/db/seed_data.dart
 M test/data/app_database_test.dart
 M test/data/priority_repository_test.dart
 M test/support/in_memory_db.dart
 M test/support/test_app.dart
 M test/widget/priority_screen_test.dart
?? docs/tasks/T35.md
?? docs/tasks/T36.md
```

`HEAD` adalah `62efa6d`, dan T35/T36 belum di-commit.

```text
$ dart format --line-length 90 --output=none --set-exit-if-changed .
Formatted 154 files (0 changed) in 2.54 seconds.
EXIT:0
```

```text
$ flutter analyze
Analyzing flutter-crud...
No issues found! (ran in 69.8s)
EXIT:0
```

```text
$ flutter test
00:27 +309: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: failures server error shows the generic message
00:27 +310: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: failures invalid shows the generic message
00:28 +311: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: failures unauthorized shows the generic message
00:28 +312: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: consent decline makes no call
00:28 +313: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: consent accept proceeds and the next scan skips the dialog
00:29 +314: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: image sources camera and gallery reach the repository
00:29 +315: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: image sources a cancelled picker makes no call
00:30 +316: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: image sources a HEIC-like file stops before upload
00:30 +317: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan writes a normal transaction row
00:31 +318: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan scan items are edited, saved, and shown on the detail screen
00:32 +319: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan deleting a row then saving writes the reduced total
00:33 +320: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan saving an emptied list keeps the scanned nominal
00:34 +321: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan closing dirty: Tetap disini stays, Batal discards and returns
00:34 +322: D:/TUGAS-KULIAH/aplikasi-flutter/flutter-crud/test/widget/receipt_scan_flow_test.dart: saving after a scan saving with an invalid row is blocked on the page
00:35 +323: All tests passed!
EXIT:0
```

Total: **323 lulus, 0 gagal**.

```text
$ flutter build apk --debug
Your project is configured with Android NDK 28.0.13004108, but the following plugin(s) depend on a different Android NDK version:
- connectivity_plus requires Android NDK 28.2.13676358
- flutter_plugin_android_lifecycle requires Android NDK 28.2.13676358
- image_picker_android requires Android NDK 28.2.13676358
- shared_preferences_android requires Android NDK 28.2.13676358
- sqflite_android requires Android NDK 28.2.13676358
Fix this issue by using the highest Android NDK version (they are backward compatible).
Add the following to D:\TUGAS-KULIAH\aplikasi-flutter\flutter-crud\android\app\build.gradle.kts:

    android {
        ndkVersion = "28.2.13676358"
        ...
    }
Running Gradle task 'assembleDebug'...                              5.7s
√ Built build\app\outputs\flutter-apk\app-debug.apk
EXIT:0
```

Build **berhasil**. Peringatan NDK sesuai catatan `AGENTS.md` dan bukan kegagalan.

```text
$ git show HEAD:PROGRESS.md | grep -n "318"
516:  318 green, `flutter build apk --debug` built
```

Jumlah tes lama: **318**. Jumlah tes baru: **323** (`318 + 5`).

## 2. Berkas yang berubah pada T35 dan T36

**Status: GAGAL untuk perintah berbasis rentang commit; LULUS untuk verifikasi working tree.**

Perintah yang diminta menghasilkan keluaran kosong karena T35/T36 belum di-commit:

```text
$ git diff --stat 62efa6d..HEAD
```

Verifikasi pengganti terhadap working tree:

```text
$ git diff --stat HEAD
 AGENTS.md                               |  1 +
 PROGRESS.md                             | 18 +++++-
 README.md                               | 11 ++--
 docs/ARCHITECTURE.md                    |  6 +-
 docs/DATABASE.md                        | 15 ++---
 docs/LAPORAN.md                         | 17 +++---
 docs/PRD.md                             | 24 ++++----
 docs/features/saw/README.md             | 26 ++++++++-
 docs/tasks/T34.md                       |  2 +
 lib/core/db/app_database.dart           | 13 ++++-
 lib/core/db/seed_data.dart              |  7 ++-
 test/data/app_database_test.dart        | 99 +++++++++++++++++++++++----------
 test/data/priority_repository_test.dart | 50 ++++++++++++++++--
 test/support/in_memory_db.dart          | 17 +++---
 test/support/test_app.dart              |  7 +--
 test/widget/priority_screen_test.dart   | 10 ++++
 16 files changed, 232 insertions(+), 91 deletions(-)
```

Klasifikasi:

| Berkas | Bagian | Status |
|---|---|---|
| `lib/core/db/app_database.dart` | T35 | Sesuai daftar |
| `lib/core/db/seed_data.dart` | T35 | Sesuai daftar |
| `test/support/in_memory_db.dart` | T35 | Sesuai daftar |
| `test/support/test_app.dart` | T35 | Sesuai daftar |
| `test/data/app_database_test.dart` | T35 | Sesuai daftar |
| `test/data/priority_repository_test.dart` | T35 | Sesuai daftar |
| `test/widget/priority_screen_test.dart` | T35 | Sesuai daftar |
| `README.md` | T36 | Sesuai daftar |
| `docs/PRD.md` | T36 | Sesuai daftar |
| `docs/DATABASE.md` | T36 | Sesuai daftar |
| `docs/LAPORAN.md` | T36 | Sesuai daftar |
| `docs/features/saw/README.md` | T36 | Sesuai daftar |
| `docs/tasks/T34.md` | T36 | Sesuai daftar |
| `PROGRESS.md` | T35/T36 | Sesuai daftar |
| `AGENTS.md` | T36 | Sesuai daftar |
| `docs/ARCHITECTURE.md` | T36 | **Di luar daftar**, isi benar |
| `docs/tasks/T35.md` | T35 | **Baru/untracked**, definisi tugas |
| `docs/tasks/T36.md` | T36 | **Baru/untracked**, definisi tugas |

Bukti path terlarang tidak berubah:

```text
$ git diff --name-only HEAD -- lib
lib/core/db/app_database.dart
lib/core/db/seed_data.dart
```

```text
$ git diff --stat HEAD -- lib/features/priority/domain
(tidak ada keluaran)
```

Karena hanya dua berkas `lib/` yang berubah, tidak ada perubahan pada UI, widget, layout, atau teks antarmuka. Pada `lib/core/db/app_database.dart`, diff hanya menyentuh flag demo, konstruktor, field `includeDemoData`, dan panggilan `seedDatabase` di `onCreate`. `schemaVersion = 5` (baris 8), DDL, `_migrate` (baris 172), `_addKategoriNecessity`, dan `onUpgrade: _migrate` tidak berubah.

`git status` akhir tidak bersih karena perubahan T35/T36 memang belum di-commit. Tidak ada `test/tmp_report_test.dart` yang tertinggal.

## 3. Pemeriksaan perilaku T35

**Status: LULUS**

Tanda tangan dan flag demo:

```dart
// lib/core/db/seed_data.dart:14
Future<void> seedDatabase(DatabaseExecutor db, {required bool includeSamples}) async {
```

```dart
// lib/core/db/seed_data.dart:33
if (!includeSamples) return;
```

```dart
// lib/core/db/app_database.dart:10
const bool _demoDataFlag = bool.fromEnvironment('CAQU_DEMO_DATA');
```

```dart
// lib/core/db/app_database.dart:100-101
AppDatabase({this.databaseFactoryOverride, this.pathOverride, bool? includeDemoData})
  : includeDemoData = includeDemoData ?? _demoDataFlag;
```

```dart
// lib/core/db/app_database.dart:139-141
await db.transaction(
  (txn) => seedDatabase(txn, includeSamples: includeDemoData),
);
```

`seedCategories` dan `seedTransactions` tidak berubah. Diff `seed_data.dart` hanya menunjukkan perubahan komentar, signature, dan early return; tidak ada elemen daftar yang tersentuh.

Jumlah data diperoleh dari tes sementara dan tes permanen:

```text
DEFAULT_COUNTS kategori=10 dompet=1 transaksi=0
DEMO_COUNTS kategori=10 dompet=1 transaksi=23
```

Tes permanen juga menegaskan hal yang sama:

- `test/data/app_database_test.dart:179-183` — default: `seedCategories.length`, 1 wallet, 0 transaksi.
- `test/data/app_database_test.dart:200-202` — `includeDemoData: true`: `seedTransactions.length`.

Pemasangan default: **10 kategori, 1 dompet, 0 transaksi**.
Pemasangan demo: **10 kategori, 1 dompet, 23 transaksi**.

Jalur upgrade:

- `_migrate` tidak berubah; diff hanya menyentuh `onCreate`.
- Grup `migration` di `app_database_test.dart` tidak berubah.
- Tes upgrade yang ada tetap memeriksa baris lama: v1 mempertahankan baris, v2 mempertahankan baris, v3 mempertahankan item, v4 mempertahankan dua kategori dan mengisi `tingkat_kebutuhan`.
- Tidak ada tes baru yang menambah atau menghapus baris pada database hasil pembaruan.

## 4. Peringkat data demo

**Status: LULUS**

Tes regresi: `test/data/priority_repository_test.dart`, nama tes `the demo data ranks the expected categories and scores` (baris 197-226).

Nilai yang diharapkan dan toleransi:

```dart
const expected = <(String, double)>[
  ('Belanja', 0.7364),
  ('Makanan', 0.4418),
  ('Pendidikan', 0.4358),
  ('Cicilan', 0.3772),
  ('Hiburan', 0.3418),
  ('Kebutuhan Keluarga', 0.3378),
  ('Tagihan', 0.2397),
  ('Kesehatan', 0.1753),
  ('Transport', 0.1660),
];
...
expect(
  data.results[index].score,
  closeTo(expected[index].$2, 1e-4),
  ...
);
```

`git diff HEAD -- test/data/priority_repository_test.dart` menunjukkan sembilan pasangan nama/skor di atas sama dengan tabel T35, dengan toleransi `1e-4`.

Hasil tes sementara:

| Rank | Kategori | Skor | C1 porsi | C2 kenaikan (Rp) | C3 frekuensi | C4 kebutuhan | C1 norm | C2 norm | C3 norm | C4 norm |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Belanja | 0.736408 | 0.281893 | 285000 | 1 | 3 | 1.000000 | 1.000000 | 0.250000 | 0.666667 |
| 2 | Makanan | 0.441797 | 0.061728 | 50000 | 4 | 5 | 0.218978 | 0.175439 | 1.000000 | 0.400000 |
| 3 | Pendidikan | 0.435769 | 0.203704 | 0 | 2 | 4 | 0.722628 | 0.000000 | 0.500000 | 0.500000 |
| 4 | Cicilan | 0.377229 | 0.205761 | 0 | 1 | 4 | 0.729927 | 0.000000 | 0.250000 | 0.500000 |
| 5 | Hiburan | 0.341806 | 0.037037 | 0 | 1 | 2 | 0.131387 | 0.000000 | 0.250000 | 1.000000 |
| 6 | Kebutuhan Keluarga | 0.337773 | 0.144033 | 50000 | 1 | 5 | 0.510949 | 0.175439 | 0.250000 | 0.400000 |
| 7 | Tagihan | 0.239724 | 0.041152 | 20000 | 1 | 4 | 0.145985 | 0.070175 | 0.250000 | 0.500000 |
| 8 | Kesehatan | 0.175329 | 0.017284 | 0 | 1 | 5 | 0.061314 | 0.000000 | 0.250000 | 0.400000 |
| 9 | Transport | 0.166041 | 0.007407 | 0 | 1 | 5 | 0.026277 | 0.000000 | 0.250000 | 0.400000 |

Perbandingan dengan nilai yang diharapkan:

| Kategori | Diharapkan | Aktual | Selisih |
|---|---:|---:|---:|
| Belanja | 0.7364 | 0.736408 | 0.000008 |
| Makanan | 0.4418 | 0.441797 | 0.000003 |
| Pendidikan | 0.4358 | 0.435769 | 0.000031 |
| Cicilan | 0.3772 | 0.377229 | 0.000029 |
| Hiburan | 0.3418 | 0.341806 | 0.000006 |
| Kebutuhan Keluarga | 0.3378 | 0.337773 | 0.000027 |
| Tagihan | 0.2397 | 0.239724 | 0.000024 |
| Kesehatan | 0.1753 | 0.175329 | 0.000029 |
| Transport | 0.1660 | 0.166041 | 0.000041 |

Semua selisih di bawah `1e-4`. Tidak ada perbedaan yang perlu dilaporkan.

Total dan jumlah transaksi:

```text
MONTH=2026-11
TOTAL_CURRENT=2430000
TOTAL_PREVIOUS=2210000
HAS_PREVIOUS_MONTH_DATA=true
```

| Kategori | Jumlah transaksi | Total |
|---|---:|---:|
| Belanja | 1 | 685000 |
| Cicilan | 1 | 500000 |
| Pendidikan | 2 | 495000 |
| Kebutuhan Keluarga | 1 | 350000 |
| Makanan | 4 | 150000 |
| Tagihan | 1 | 100000 |
| Hiburan | 1 | 90000 |
| Kesehatan | 1 | 42000 |
| Transport | 1 | 18000 |

Tes sementara sudah dihapus. `git status` tidak lagi memuat `tmp_report_test.dart`.

## 5. Fakta untuk laporan mata kuliah

**Status: LULUS**

Empat kriteria:

| Kode | Kriteria | Arah | Bobot |
|---|---|---|---:|
| C1 | Porsi pengeluaran | benefit | 0.2651 |
| C2 | Kenaikan nominal | benefit | 0.2465 |
| C3 | Frekuensi transaksi | benefit | 0.2419 |
| C4 | Tingkat kebutuhan | cost | 0.2465 |

Sumber: `lib/features/priority/domain/saw_criterion.dart:6-9`.

Normalisasi:

```dart
double normalise(SawCriterion criterion, num value) {
  if (criterion.direction == SawDirection.benefit) {
    final top = maximum[criterion]!;
    return top == 0 ? 0 : value / top;
  }
  final bottom = minimum[criterion]!;
  return value == 0 ? 0 : bottom / value;
}
```

Sumber: `saw_calculator.dart:37-44`.

Urutan pemecah seri:

```dart
results.sort((a, b) {
  final byScore = b.score.compareTo(a.score);
  if (byScore != 0) return byScore;
  final byExpense = b.alternative.expense.compareTo(a.alternative.expense);
  if (byExpense != 0) return byExpense;
  return a.alternative.name.compareTo(b.alternative.name);
});
```

Sumber: `saw_calculator.dart:64-70`.

Aturan C2:

```dart
int get increase {
  final previous = previousExpense;
  if (previous == null) return 0;
  return expense > previous ? expense - previous : 0;
}
```

Sumber: `saw_alternative.dart:25-29`.

```dart
previousExpense: hasPreviousMonthData
    ? previousByCategory[row['kategori_id'] as int?] ?? 0
    : null,
```

Sumber: `priority_repository_sqflite.dart:72-74`.

Jika bulan lalu tidak punya data sama sekali, `previousExpense` bernilai `null` dan C2 menjadi `0`. Jika bulan lalu punya data tetapi kategori baru muncul di bulan berjalan, `previousExpense` menjadi `0`, sehingga C2 adalah seluruh pengeluaran kategori itu.

“Tanpa Kategori”:

```dart
coalesce(k.nama, 'Tanpa Kategori') AS nama,
coalesce(k.icon_code, 0) AS icon_code,
coalesce(k.color_value, 0) AS color_value,
coalesce(k.tingkat_kebutuhan, 3) AS necessity,
...
LEFT JOIN kategori k ON k.id = t.kategori_id
...
GROUP BY k.id
```

Sumber: `priority_repository_sqflite.dart:27-38`.

Transaksi dengan `kategori_id` null membentuk alternatif bernama “Tanpa Kategori”, icon/color `0`, necessity `3`, dan ikut diperingkat karena masuk ke `alternatives` dan `SawCalculator.rank`. Tes `priority_repository_test.dart:69-73` menegaskan nilai-nilai tersebut.

Label tingkat kebutuhan:

```dart
1 => 'Tidak dibutuhkan',
2 => 'Kurang dibutuhkan',
3 => 'Cukup dibutuhkan',
4 => 'Dibutuhkan',
_ => 'Sangat dibutuhkan',
```

Sumber: `lib/core/utils/necessity_format.dart:3-8`. Nilai 5 memakai label `Sangat dibutuhkan`.

Sepuluh kategori bawaan:

| Kategori | Necessity |
|---|---:|
| Makanan | 5 |
| Belanja | 3 |
| Transport | 5 |
| Hiburan | 2 |
| Tagihan | 4 |
| Cicilan | 4 |
| Kebutuhan Keluarga | 5 |
| Kesehatan | 5 |
| Pendidikan | 4 |
| Lainnya | 3 |

Dua puluh tiga baris data demo:

| No | Judul | Nominal | Tipe | Kategori | Bulan |
|---:|---|---:|---|---|---|
| 1 | Makan siang warung | 28000 | expense | Makanan | berjalan |
| 2 | Kopi susu | 22000 | expense | Makanan | berjalan |
| 3 | Ojek ke kampus | 18000 | expense | Transport | berjalan |
| 4 | Beliebook | 145000 | expense | Pendidikan | berjalan |
| 5 | Belanja bulanan | 685000 | expense | Belanja | berjalan |
| 6 | Bilig pulsa | 100000 | expense | Tagihan | berjalan |
| 7 | Nonton bioskop | 90000 | expense | Hiburan | berjalan |
| 8 | Obat headache | 42000 | expense | Kesehatan | berjalan |
| 9 | Kelas desain | 350000 | expense | Pendidikan | berjalan |
| 10 | Makan malam | 65000 | expense | Makanan | berjalan |
| 11 | Kerja part time | 2500000 | income | — | berjalan |
| 12 | Jajan sore | 35000 | expense | Makanan | berjalan |
| 13 | Angsuran motor | 500000 | expense | Cicilan | berjalan |
| 14 | Belanja kebutuhan rumah | 350000 | expense | Kebutuhan Keluarga | berjalan |
| 15 | Belanja bulan lalu | 400000 | expense | Belanja | lalu |
| 16 | Angsuran bulan lalu | 500000 | expense | Cicilan | lalu |
| 17 | Kelas bulan lalu | 600000 | expense | Pendidikan | lalu |
| 18 | Kebutuhan rumah bulan lalu | 300000 | expense | Kebutuhan Keluarga | lalu |
| 19 | Makan bulan lalu | 100000 | expense | Makanan | lalu |
| 20 | Tagihan bulan lalu | 80000 | expense | Tagihan | lalu |
| 21 | Hiburan bulan lalu | 150000 | expense | Hiburan | lalu |
| 22 | Obat bulan lalu | 50000 | expense | Kesehatan | lalu |
| 23 | Transport bulan lalu | 30000 | expense | Transport | lalu |

## 6. Kegunaan pada pemasangan baru

**Status: LULUS untuk perilaku, GAGAL untuk klaim dokumentasi PIN.**

Langkah sebenarnya pada pemasangan kosong:

1. **PIN tidak wajib.** Jika belum ada PIN, `app.dart:68-70` langsung membuka `AppShell`, bukan `CreatePinScreen`. PIN dapat diaktifkan dari Profil melalui `profile_screen.dart:272-279`.
2. **Dompet sudah ada.** `seedDatabase` selalu membuat `Dompet Utama` dengan `saldo: 0` (`seed_data.dart:27-31`). Tidak ada layar pengisian saldo awal.
3. **Pemasukan harus dicatat lebih dulu.** Saldo dompet dihitung dari transaksi (`wallet_repository_sqflite.dart:11-18`), bukan dari kolom saldo awal. Tanpa pemasukan, pengeluaran tidak bisa disimpan.

Penjaga saldo:

```dart
int _walletAvailable(Wallet wallet) {
  final existing = widget.transaction;
  if (existing != null && !existing.tipe.isIncome && existing.dompetId == wallet.id) {
    return wallet.saldo + existing.nominal;
  }
  return wallet.saldo;
}

bool _walletAffordable(Wallet wallet, int? amount) {
  if (_tipe.isIncome || amount == null) return true;
  return _walletAvailable(wallet) >= amount;
}
```

Sumber: `transaction_form_screen.dart:574-587`.

```dart
final affordable =
    selected != null && _walletAffordable(selected, parseNominal(_amount.text));
final valid =
    _dompetId != null && (!_wantsKategori || _kategoriId != null) && affordable;
if (!(_formKey.currentState?.validate() ?? false) || !valid) return;
```

Sumber: `transaction_form_screen.dart:655-659`.

Pesan yang tampil saat semua dompet tidak cukup:

```dart
'Tidak ada dompet dengan saldo cukup.',
```

Sumber: `transaction_form_screen.dart:940`.

Tidak ada layar saldo awal. Pembuatan dompet hanya meminta nama:

```dart
final nama = await showWalletNameDialog(context);
if (nama == null) return;
await ref.read(walletRepositoryProvider).insert(nama);
```

Sumber: `dompet_screen.dart:121-125`; dialog hanya berisi field `Nama dompet` di `wallet_name_dialog.dart:65-72`. `WalletRepositorySqflite.insert` tidak menulis saldo (`wallet_repository_sqflite.dart:33-42`).

Temuan dokumentasi: `README.md:75` menyatakan “Peluncuran pertama meminta Anda membuat PIN.” Ini **GAGAL** diverifikasi terhadap kode. `docs/PRD.md:16` justru menyatakan “The app lock is optional. On first launch the app opens straight in”. Kode `app.dart:68-70` juga membuka `AppShell` saat PIN belum dikonfigurasi.

## 7. Pemeriksaan dokumentasi T36

**Status keseluruhan: GAGAL secara harfiah pada grep data contoh; butir lainnya LULUS.**

### 7.1 `Masyarakat`

```text
$ grep -rn -i "Masyarakat" docs/features/saw/README.md
0 matches for 'Masyarakat'
EXIT:1
```

**LULUS** — tidak ada kecocokan.

### 7.2 T35/T36 di PROGRESS.md

```text
$ grep -n "T35\|T36" PROGRESS.md
PROGRESS.md:517:- [x] **T35** — Zero transactions on a fresh install (sample data behind a build flag)
PROGRESS.md:525:- [x] **T36** — Docs sync after T35
```

**LULUS** — keduanya ada dan sudah dicentang.

### 7.3 T34

```text
$ head -5 docs/tasks/T34.md
# T34 — Demo data, course report, and final verification

Partly superseded by T35: a fresh install no longer seeds sample transactions; they are demo data behind `CAQU_DEMO_DATA`.

**Depends on:** T33
```

**LULUS** — baris “Partly superseded by T35” ada.

### 7.4 Grep sample data

```text
$ grep -rn -i -E "23 (transaksi|sample)|twenty-three|dua puluh tiga|Data contoh" README.md AGENTS.md PROGRESS.md docs
27 matches in 11 files
```

**GAGAL secara harfiah**, karena hasilnya bukan hanya baris yang menyatakan data demo di balik flag. Rincian:

| Lokasi | Isi | Penilaian |
|---|---|---|
| `AGENTS.md:55` | demo build 23 sample transactions | Benar |
| `PROGRESS.md:521` | build demo 23 transaksi | Benar |
| `README.md:76` | “Data contoh untuk demo diaktifkan...” | Benar |
| `README.md:78` | pemasangan lama mungkin berisi 23 transaksi contoh | Benar |
| `docs/DATABASE.md:658` | 23 sample transactions optional demo data | Benar |
| `docs/LAPORAN.md:466` | data contoh hanya pada build demo | Benar |
| `docs/LAPORAN.md:469` | pemasangan lama masih berisi 23 transaksi contoh | Benar |
| `docs/PRD.md:261` | demo build adds 23 sample transactions | Benar |
| `docs/features/saw/README.md:122` | 23 samples only with `CAQU_DEMO_DATA=true` | Benar |
| `docs/tasks/T15.md:40` | instruksi menampilkan chip “Data contoh” | Usang |
| `docs/tasks/T27.md:35` | chip “Data contoh” | Usang |
| `docs/tasks/T35.md:9` | konteks “currently seeds ... 23 sample” | Usang sebagai klaim sekarang; valid sebagai konteks sebelum T35 |
| `docs/tasks/T35.md:11` | sample rows would be ranked | Usang sebagai kondisi sebelum T35 |
| `docs/tasks/T35.md:12` | chip “Data contoh” no longer exists | Benar |
| `docs/tasks/T35.md:15` | 23 sample rows stay as demo data | Benar |
| `docs/tasks/T36.md:8` | fresh install no transactions | Benar |
| `docs/tasks/T36.md:15` | instruksi memeriksa “Data contoh” | Benar sebagai instruksi |
| `docs/tasks/T36.md:29` | old installs may contain 23 samples | Benar |
| `docs/tasks/T36.md:30` | remove chip claim unless code has it | Benar sebagai instruksi |
| `docs/tasks/T36.md:33` | 23 samples 14/9/1 only with flag | Benar |
| `docs/tasks/T36.md:40` | categories/wallet always; 23 only with flag | Benar |
| `docs/tasks/T36.md:44` | kutipan limitation lama | Kutipan historis |
| `docs/tasks/T36.md:45` | kutipan “Dua puluh tiga transaksi contoh...” | Kutipan historis |
| `docs/tasks/T36.md:46` | old installs 23 samples | Benar |
| `docs/tasks/T36.md:48` | instruksi mencari “Data contoh” | Benar sebagai instruksi |
| `docs/tasks/T36.md:73` | perintah gate grep | Benar sebagai instruksi |
| `docs/tasks/T36.md:75` | gate “No document claims a Data contoh chip” | Benar sebagai instruksi |

Dokumen aktif (`README`, `PRD`, `DATABASE`, `LAPORAN`, `saw/README`, `AGENTS`, `PROGRESS`) sudah benar. Yang masih usang adalah arsip tugas `T15.md`, `T27.md`, dan konteks “sebelum T35” di `T35.md`.

### 7.5 Bagian Demo dataset

```text
$ grep -n "Demo dataset\|^| Rank\|^|---\|^| 1 \|^| 2 " docs/features/saw/README.md
20:## 7. Demo dataset
128:| Rank | Category | Score |
129:|---|---|---|
130:| 1 | Belanja | 0.7364 |
131:| 2 | Makanan | 0.4418 |
```

Kutipan bagian:

```markdown
## 7. Demo dataset

The 23 sample transactions are applied only with `--dart-define=CAQU_DEMO_DATA=true`: 14 rows in
the running month, 9 in the previous month, and 1 income. They are the simulation dataset used in
the course report, not data that ships in a default install.

| Rank | Category | Score |
|---|---|---|
| 1 | Belanja | 0.7364 |
```

**LULUS** — judul dan tabel peringkat ada, dan sembilan skornya sama dengan tabel T35.

### 7.6 Klaim PIN di README

`README.md:75`:

```text
Peluncuran pertama meminta Anda membuat PIN.
```

**GAGAL** — kode `app.dart:68-70` membuka `AppShell` saat PIN belum ada, dan `docs/PRD.md:16` menyatakan lock bersifat opsional. Ini juga bertentangan dengan tugas T36 yang meminta kalimat tersebut dipertahankan.

## 8. Penyimpangan dan masalah terbuka

**Status: ADA PENYIMPANGAN.**

1. **T35/T36 belum di-commit.** `git diff --stat 62efa6d..HEAD` kosong; seluruh perubahan hanya ada di working tree. Karena itu perintah diff berbasis commit tidak dapat memverifikasi T35/T36, dan `git status` akhir tidak mungkin bersih tanpa commit. Tidak ada commit yang dibuat.
2. **`docs/ARCHITECTURE.md` di luar daftar T36.** Perubahan isinya benar dan diperlukan, tetapi tetap merupakan penyimpangan dari daftar berkas eksplisit T36.
3. **`docs/tasks/T35.md` dan `docs/tasks/T36.md` untracked.** Keduanya adalah definisi tugas, bukan berkas implementasi; tetap di luar daftar perubahan yang diminta.
4. **Grep T36 gagal secara harfiah.** `docs/tasks/T15.md:40`, `docs/tasks/T27.md:35`, dan konteks “sebelum T35” di `T35.md` masih menyebut chip/23 sampel dengan cara lama. Dokumen aktif sudah benar.
5. **README salah soal PIN.** `README.md:75` menyatakan PIN diminta saat peluncuran pertama, padahal PIN opsional dan aplikasi langsung membuka `AppShell`. `docs/tasks/T14.md:50` juga menyimpan klaim historis “first run lands on Create PIN”.
6. **Pemeriksaan manual T35 “tambah satu pengeluaran” tidak dilakukan.** Pada install kosong, `Dompet Utama` bersaldo `Rp 0`; pengeluaran diblokir dengan `'Tidak ada dompet dengan saldo cukup.'`. Pengguna harus mencatat pemasukan lebih dulu. Empty state dan ranking demo sudah diverifikasi, tetapi alur tambah satu pengeluaran belum dijalankan di perangkat.
7. **Tidak ada layar saldo awal.** Pengguna baru tidak bisa mengisi saldo dompet secara langsung; saldo hanya terbentuk dari transaksi pemasukan. Ini bukan perubahan T35, tetapi relevan untuk kegunaan pemasangan baru.
8. **Peringatan NDK saat build** tetap muncul (`28.0.13004108` vs `28.2.13676358`). Build berhasil; ini sesuai catatan mesin di `AGENTS.md`.

GAGAL: (1) perintah `git diff --stat 62efa6d..HEAD` kosong dan `git status` akhir tidak bersih karena T35/T36 belum di-commit; (2) grep T36 masih memuat klaim chip/23 sampel historis di T15/T27 dan konteks lama T35; (3) `README.md:75` serta asumsi PIN pada T36 tidak sesuai kode; (4) pemeriksaan manual tambah satu pengeluaran T35 belum dilakukan karena saldo dompet awal Rp 0.
