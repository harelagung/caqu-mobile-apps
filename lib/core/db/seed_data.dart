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
    final salaryDay = sample.salaryDay;
    if (salaryDay != null) {
      final day = today.day >= salaryDay ? salaryDay : 1;
      return DateTime(today.year, today.month, day).millisecondsSinceEpoch;
    }
    final day = today.day - sample.dayOffset;
    return DateTime(today.year, today.month, day < 1 ? 1 : day).millisecondsSinceEpoch;
  }
  return DateTime(
    today.year,
    today.month - sample.monthsAgo,
    sample.dayOfMonth ?? sample.salaryDay ?? 15,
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
  SeedCategory('Tempat Tinggal', styleTempatTinggal, 5),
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
    this.salaryDay,
  });

  final String judul;
  final int nominal;
  final String tipe;

  /// Null for income. The form does not offer a category there, so a sample income carrying one
  /// would be a state no user can reproduce.
  final String? kategori;

  /// Days before install day, for a row in the current month.
  final int dayOffset;

  /// Whole calendar months before the install month. Non-zero rows use [dayOfMonth] or
  /// [salaryDay].
  final int monthsAgo;

  final int? dayOfMonth;

  /// The day a salary lands. In the current month it falls back to the first when payday has not
  /// arrived yet, so the demo still has an income row on any install date.
  final int? salaryDay;
}

/// Ninety rows: thirty in each of the running month and the two before it. Each month carries a
/// Rp 5.000.000 salary and roughly Rp 4.3 million of expenses, leaving a realistic surplus. Dated
/// relative to install time rather than hard-coded, because a fixed date puts every sample in a
/// past period within a month.
const seedTransactions = <SeedTransaction>[
  SeedTransaction(judul: 'Gaji bulanan', nominal: 5000000, tipe: 'income', salaryDay: 25),
  SeedTransaction(
    judul: 'Sewa kos',
    nominal: 900000,
    tipe: 'expense',
    kategori: 'Tempat Tinggal',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Listrik',
    nominal: 180000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Air',
    nominal: 60000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Internet',
    nominal: 150000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Pulsa',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Cicilan motor',
    nominal: 400000,
    tipe: 'expense',
    kategori: 'Cicilan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Kirim ke orang tua',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Kebutuhan rumah',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Kursus desain',
    nominal: 200000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Obat dan vitamin',
    nominal: 80000,
    tipe: 'expense',
    kategori: 'Kesehatan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Bensin motor',
    nominal: 120000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Servis ringan motor',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 40000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 45000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Kopi dan jajan',
    nominal: 30000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Makan di luar',
    nominal: 80000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 2,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 60000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Belanja bulanan',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOffset: 3,
  ),
  SeedTransaction(
    judul: 'Belanja rumah',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Nonton bioskop',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOffset: 1,
  ),
  SeedTransaction(
    judul: 'Langganan musik',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Donasi',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Lainnya',
    dayOffset: 0,
  ),
  SeedTransaction(
    judul: 'Gaji bulanan',
    nominal: 5000000,
    tipe: 'income',
    salaryDay: 25,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Sewa kos',
    nominal: 900000,
    tipe: 'expense',
    kategori: 'Tempat Tinggal',
    dayOfMonth: 3,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Listrik',
    nominal: 175000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 4,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Air',
    nominal: 55000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 4,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Internet',
    nominal: 150000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 5,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Pulsa',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 8,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Cicilan motor',
    nominal: 400000,
    tipe: 'expense',
    kategori: 'Cicilan',
    dayOfMonth: 10,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Kirim ke orang tua',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOfMonth: 2,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Kebutuhan rumah',
    nominal: 120000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOfMonth: 15,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Kursus desain',
    nominal: 200000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    dayOfMonth: 7,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Obat dan vitamin',
    nominal: 75000,
    tipe: 'expense',
    kategori: 'Kesehatan',
    dayOfMonth: 14,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Bensin motor',
    nominal: 120000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 3,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 6,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 6,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 13,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 13,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Servis ringan motor',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 18,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 4,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 11,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 40000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 1,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 45000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 2,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Kopi dan jajan',
    nominal: 30000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 6,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Makan di luar',
    nominal: 80000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 9,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 12,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 60000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 16,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Belanja bulanan',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOfMonth: 5,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Belanja rumah',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOfMonth: 17,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Nonton bioskop',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOfMonth: 8,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Langganan musik',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOfMonth: 19,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Donasi',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Lainnya',
    dayOfMonth: 20,
    monthsAgo: 1,
  ),
  SeedTransaction(
    judul: 'Gaji bulanan',
    nominal: 5000000,
    tipe: 'income',
    salaryDay: 25,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Sewa kos',
    nominal: 900000,
    tipe: 'expense',
    kategori: 'Tempat Tinggal',
    dayOfMonth: 2,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Listrik',
    nominal: 190000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 5,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Air',
    nominal: 60000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 5,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Internet',
    nominal: 150000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 6,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Pulsa',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Tagihan',
    dayOfMonth: 9,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Cicilan motor',
    nominal: 400000,
    tipe: 'expense',
    kategori: 'Cicilan',
    dayOfMonth: 10,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Kirim ke orang tua',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOfMonth: 1,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Kebutuhan rumah',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Kebutuhan Keluarga',
    dayOfMonth: 14,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Kursus desain',
    nominal: 200000,
    tipe: 'expense',
    kategori: 'Pendidikan',
    dayOfMonth: 8,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Obat dan vitamin',
    nominal: 85000,
    tipe: 'expense',
    kategori: 'Kesehatan',
    dayOfMonth: 13,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Bensin motor',
    nominal: 130000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 4,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 7,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 7,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Ojek ke kampus',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 12,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Ojek pulang',
    nominal: 25000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 12,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Servis ringan motor',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Transport',
    dayOfMonth: 16,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 2,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Belanja makan mingguan',
    nominal: 350000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 9,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 45000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 1,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 3,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Kopi dan jajan',
    nominal: 30000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 7,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Makan di luar',
    nominal: 75000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 10,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Makan siang',
    nominal: 55000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 11,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Makan malam',
    nominal: 60000,
    tipe: 'expense',
    kategori: 'Makanan',
    dayOfMonth: 15,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Belanja bulanan',
    nominal: 250000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOfMonth: 6,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Belanja rumah',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Belanja',
    dayOfMonth: 18,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Nonton bioskop',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOfMonth: 9,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Langganan musik',
    nominal: 50000,
    tipe: 'expense',
    kategori: 'Hiburan',
    dayOfMonth: 20,
    monthsAgo: 2,
  ),
  SeedTransaction(
    judul: 'Donasi',
    nominal: 100000,
    tipe: 'expense',
    kategori: 'Lainnya',
    dayOfMonth: 21,
    monthsAgo: 2,
  ),
];
