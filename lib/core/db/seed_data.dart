import 'package:caqu/design/category_style.dart';
import 'package:sqflite/sqflite.dart';

const _kategori = 'kategori';
const _dompet = 'dompet';
const _transaksi = 'transaksi';

const _primaryWalletName = 'Dompet Utama';

/// Applied once, inside `onCreate`. Never re-applied: a later `onUpgrade` does not seed, and
/// "Hapus Semua Data" does not either, because a reset that repopulated the sample rows would
/// make that button a lie. See DATABASE.md 6.
Future<void> seedDatabase(DatabaseExecutor db) async {
  final kategoriIds = <String, int>{};
  for (final category in seedCategories) {
    final id = await db.insert(_kategori, {
      'nama': category.nama,
      'icon_code': category.style.icon.codePoint,
      'color_value': category.style.color.toARGB32(),
      'created_at': _now,
    });
    kategoriIds[category.nama] = id;
  }

  final walletId = await db.insert(_dompet, {
    'nama': _primaryWalletName,
    'saldo': 0,
    'created_at': _now,
  });

  final today = _localToday();
  for (final sample in seedTransactions) {
    await db.insert(_transaksi, {
      'judul': sample.judul,
      'nominal': sample.nominal,
      'tipe': sample.tipe,
      'kategori_id': sample.kategori == null ? null : kategoriIds[sample.kategori],
      'dompet_id': walletId,
      'tanggal': _epochDaysAgo(today, sample.dayOffset),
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

/// Calendar arithmetic rather than `subtract(Duration(days: n))`, so stepping back a day across a
/// daylight-saving boundary cannot land on the wrong date.
int _epochDaysAgo(DateTime today, int days) =>
    DateTime(today.year, today.month, today.day - days).millisecondsSinceEpoch;

class SeedCategory {
  const SeedCategory(this.nama, this.style);

  final String nama;
  final CategoryStyle style;
}

const seedCategories = <SeedCategory>[
  SeedCategory('Makanan', styleMakanan),
  SeedCategory('Belanja', styleBelanja),
  SeedCategory('Transport', styleTransport),
  SeedCategory('Hiburan', styleHiburan),
  SeedCategory('Tagihan', styleTagihan),
  SeedCategory('Kesehatan', styleKesehatan),
  SeedCategory('Pendidikan', stylePendidikan),
  SeedCategory('Lainnya', styleLainnya),
];

class SeedTransaction {
  const SeedTransaction({
    required this.judul,
    required this.nominal,
    required this.tipe,
    required this.dayOffset,
    this.kategori,
  });

  final String judul;
  final int nominal;
  final String tipe;

  /// Null for income. The form does not offer a category there, so a sample income carrying one
  /// would be a state no user can reproduce.
  final String? kategori;

  final int dayOffset;
}

/// Twelve rows spread across the current month so the summary card and the report screen have
/// something to show on first launch. Dated relative to install time rather than hard-coded,
/// because a fixed date puts every sample in a past period within a month.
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
];
