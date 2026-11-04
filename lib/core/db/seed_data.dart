import 'package:caqu/design/category_style.dart';
import 'package:sqflite/sqflite.dart';

const _kategori = 'kategori';
const _dompet = 'dompet';
const _transaksi = 'transaksi';

const _primaryWalletName = 'Dompet Utama';

/// Applied once, inside `onCreate`. The categories and the wallet are always inserted; the sample
/// transactions are optional demo data. Never re-applied: a later `onUpgrade` does not seed, and
/// "Hapus Semua Data" does not either, because a reset that repopulated the sample rows would
/// make that button a lie. See DATABASE.md 6.
Future<void> seedDatabase(DatabaseExecutor db, {required bool includeSamples}) async {
  final kategoriIds = <String, int>{};
  for (final category in seedCategories) {
    final id = await db.insert(_kategori, {
      'nama': category.nama,
      'icon_code': category.style.icon.codePoint,
      'color_value': category.style.color.toARGB32(),
      'created_at': _now,
      'tingkat_kebutuhan': category.necessity,
    });
    kategoriIds[category.nama] = id;
  }

  final walletId = await db.insert(_dompet, {
    'nama': _primaryWalletName,
    'saldo': 0,
    'created_at': _now,
  });

  if (!includeSamples) return;

  final today = _localToday();
  for (final sample in seedTransactions) {
    await db.insert(_transaksi, {
      'judul': sample.judul,
      'nominal': sample.nominal,
      'tipe': sample.tipe,
      'kategori_id': sample.kategori == null ? null : kategoriIds[sample.kategori],
      'dompet_id': walletId,
      'tanggal': _epochDate(today, sample),
      'catatan': null,
      'created_at': _now,
    });
  }
}

int get _now => DateTime.now().millisecondsSinceEpoch;

DateTime _localToday() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

int _epochDate(DateTime today, SeedTransaction sample) {
  if (sample.monthsAgo == 0) {
    final day = today.day - sample.dayOffset;
    return DateTime(today.year, today.month, day < 1 ? 1 : day).millisecondsSinceEpoch;
  }
  return DateTime(
    today.year,
    today.month - sample.monthsAgo,
    sample.dayOfMonth ?? 15,
  ).millisecondsSinceEpoch;
}

class SeedCategory {
  const SeedCategory(this.nama, this.style, this.necessity);

  final String nama;
  final CategoryStyle style;
  final int necessity;
}

const seedCategories = <SeedCategory>[
  SeedCategory('Makanan', styleMakanan, 5),
  SeedCategory('Belanja', styleBelanja, 3),
  SeedCategory('Transport', styleTransport, 5),
  SeedCategory('Hiburan', styleHiburan, 2),
  SeedCategory('Tagihan', styleTagihan, 4),
  SeedCategory('Cicilan', styleCicilan, 4),
  SeedCategory('Kebutuhan Keluarga', styleKeluarga, 5),
  SeedCategory('Kesehatan', styleKesehatan, 5),
  SeedCategory('Pendidikan', stylePendidikan, 4),
  SeedCategory('Lainnya', styleLainnya, 3),
];

class SeedTransaction {
  const SeedTransaction({
    required this.judul,
    required this.nominal,
    required this.tipe,
    this.dayOffset = 0,
    this.kategori,
    this.monthsAgo = 0,
    this.dayOfMonth,
  });

  final String judul;
  final int nominal;
  final String tipe;

  /// Null for income. The form does not offer a category there, so a sample income carrying one
  /// would be a state no user can reproduce.
  final String? kategori;

  /// Days before install day, for a row in the current month.
  final int dayOffset;

  /// Whole calendar months before the install month. Non-zero rows use [dayOfMonth].
  final int monthsAgo;

  final int? dayOfMonth;
}

/// Twenty-three rows: fourteen in the current month and nine in the previous one, so the summary
/// card, the report, and C2 on the SAW ranking all have data on first launch. Dated relative to
/// install time rather than hard-coded, because a fixed date puts every sample in a past period
/// within a month.
const seedTransactions = <SeedTransaction>[
  SeedTransaction(
    judul: 'Makan siang warung',
    nominal: 28000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Kopi susu',
    nominal: 22000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 18000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Beliebook',
    nominal: 145000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Belanja bulanan',
    nominal: 685000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Bilig pulsa',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOffset: 4,
  ),
  SeedTransaction(
    judul: 'Nonton bioskop',
    nominal: 90000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOffset: 5,
  ),
  SeedTransaction(
    judul: 'Obat headache',
    nominal: 42000,
    tipe: 'expense',
    kategori: 'Kesehatan',
    dayOffset: 6,
  ),
  SeedTransaction(
    judul: 'Kelas desain',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    dayOffset: 7,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 65000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 8,
  ),
  SeedTransaction(
    judul: 'Kerja part time',
    nominal: 2500000,
    tipe: 'income',
    dayOffset: 10,
  ),
  SeedTransaction(
    judul: 'Jajan sore',
    nominal: 35000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 12,
  ),
  SeedTransaction(
    judul: 'Angsuran motor',
    nominal: 500000,
    tipe: 'expense',
    kategori: 'Cicilan',
    dayOffset: 9,
  ),
  SeedTransaction(
    judul: 'Belanja kebutuhan rumah',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOffset: 11,
  ),
  SeedTransaction(
    judul: 'Belanja bulan lalu',
    nominal: 400000,
    tipe: 'expense',
    kategori: 'Belanja',
    monthsAgo: 1,
    dayOfMonth: 6,
  ),
  SeedTransaction(
    judul: 'Angsuran bulan lalu',
    nominal: 500000,
    tipe: 'expense',
    kategori: 'Cicilan',
    monthsAgo: 1,
    dayOfMonth: 9,
  ),
  SeedTransaction(
    judul: 'Kelas bulan lalu',
    nominal: 600000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    monthsAgo: 1,
    dayOfMonth: 12,
  ),
  SeedTransaction(
    judul: 'Kebutuhan rumah bulan lalu',
    nominal: 300000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    monthsAgo: 1,
    dayOfMonth: 14,
  ),
  SeedTransaction(
    judul: 'Makan bulan lalu',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Makanan',
    monthsAgo: 1,
    dayOfMonth: 18,
  ),
  SeedTransaction(
    judul: 'Tagihan bulan lalu',
    nominal: 80000,
    tipe: 'expense',
    kategori: 'Tagihan',
    monthsAgo: 1,
    dayOfMonth: 20,
  ),
  SeedTransaction(
    judul: 'Hiburan bulan lalu',
    nominal: 150000,
    tipe: 'expense',
    kategori: 'Hiburan',
    monthsAgo: 1,
    dayOfMonth: 22,
  ),
  SeedTransaction(
    judul: 'Obat bulan lalu',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Kesehatan',
    monthsAgo: 1,
    dayOfMonth: 24,
  ),
  SeedTransaction(
    judul: 'Transport bulan lalu',
    nominal: 30000,
    tipe: 'expense',
    kategori: 'Transport',
    monthsAgo: 1,
    dayOfMonth: 26,
  ),
];
