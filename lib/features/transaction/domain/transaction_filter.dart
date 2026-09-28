import 'package:caqu/core/utils/date_format.dart';

import 'transaction.dart';

enum TransactionSort { terbaru, terlama, terbesar, terkecil }

enum TransactionPeriod { bulanIni, bulanLalu, semua }

/// The one filter state in the app. The period chip, the summary card, and the list all read
/// this, which is why they cannot disagree.
///
/// Holds only [from] and [to] — never a period enum alongside them. Two representations of one
/// concept is how a chip says "Semua" while the list still shows a month. The period a range
/// corresponds to is *derived* by [periodLabelFor] for display.
class TransactionFilter {
  const TransactionFilter({
    this.kategoriId,
    this.tipe,
    this.from,
    this.to,
    this.sort = TransactionSort.terbaru,
  });

  final int? kategoriId;
  final TransactionType? tipe;

  /// Inclusive.
  final DateTime? from;

  /// Exclusive. Half-open ranges mean a month boundary needs no special case for its last day.
  final DateTime? to;

  final TransactionSort sort;

  static TransactionFilter forPeriod(TransactionPeriod period, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return switch (period) {
      TransactionPeriod.bulanIni => TransactionFilter(
        from: monthStart(today),
        to: monthEndExclusive(today),
      ),
      TransactionPeriod.bulanLalu => TransactionFilter(
        from: monthStart(monthEndExclusive(today)),
        to: monthEndExclusive(monthEndExclusive(today)),
      ),
      TransactionPeriod.semua => const TransactionFilter(),
    };
  }

  TransactionFilter cleared({required bool category, required bool type}) =>
      copyWith(kategoriId: null, clearCategory: category, tipe: null, clearType: type);

  /// Whether anything beyond the period baseline is narrowing the list. Drives the removable
  /// chip row; the period chip is not one of them because a list always has a period.
  bool get hasActiveConstraints => kategoriId != null || tipe != null;

  TransactionFilter copyWith({
    int? kategoriId,
    bool clearCategory = false,
    TransactionType? tipe,
    bool clearType = false,
    DateTime? from,
    bool clearFrom = false,
    DateTime? to,
    bool clearTo = false,
    TransactionSort? sort,
  }) => TransactionFilter(
    kategoriId: clearCategory ? null : (kategoriId ?? this.kategoriId),
    tipe: clearType ? null : (tipe ?? this.tipe),
    from: clearFrom ? null : (from ?? this.from),
    to: clearTo ? null : (to ?? this.to),
    sort: sort ?? this.sort,
  );
}

/// Which named period a range represents, for the chip label. Comparing the bounds against the
/// known period windows is what keeps the label and the range from being two truths.
TransactionPeriod? periodLabelFor(TransactionFilter filter, {DateTime? now}) {
  if (filter.from == null || filter.to == null) return TransactionPeriod.semua;
  final today = now ?? DateTime.now();
  if (_sameRange(filter, monthStart(today), monthEndExclusive(today))) {
    return TransactionPeriod.bulanIni;
  }
  if (_sameRange(
    filter,
    monthStart(monthEndExclusive(today)),
    monthEndExclusive(monthEndExclusive(today)),
  )) {
    return TransactionPeriod.bulanLalu;
  }
  return null;
}

bool _sameRange(TransactionFilter filter, DateTime from, DateTime to) =>
    filter.from == from && filter.to == to;

/// The filter's period as one line of copy, for a screen that shows totals rather than a list. A
/// custom range has no friendly name, so it names its start date rather than claiming "Semua".
String periodLabelText(TransactionFilter filter, {DateTime? now}) {
  final period = periodLabelFor(filter, now: now);
  if (period != null) return labelForPeriod(period);
  if (filter.from == null) return 'Semua';
  return formatTanggalPanjang(filter.from!);
}

String labelForPeriod(TransactionPeriod period) => switch (period) {
  TransactionPeriod.bulanIni => 'Bulan Ini',
  TransactionPeriod.bulanLalu => 'Bulan Lalu',
  TransactionPeriod.semua => 'Semua',
};

String labelForSort(TransactionSort sort) => switch (sort) {
  TransactionSort.terbaru => 'Terbaru',
  TransactionSort.terlama => 'Terlama',
  TransactionSort.terbesar => 'Nominal Tertinggi',
  TransactionSort.terkecil => 'Nominal Terendah',
};

/// The two sentences the empty list shows. Naming the active constraints is the whole point: a
/// bare "no transactions" next to three applied filter chips reads as the app losing the data.
({String title, String body}) emptyListCopy(
  TransactionFilter filter, {
  String? kategoriNama,
  DateTime? now,
}) {
  if (!filter.hasActiveConstraints) {
    return (
      title: switch (periodLabelFor(filter, now: now) ?? TransactionPeriod.semua) {
        TransactionPeriod.bulanIni => 'Belum ada transaksi di bulan ini',
        TransactionPeriod.bulanLalu => 'Belum ada transaksi di bulan lalu',
        TransactionPeriod.semua => 'Belum ada transaksi',
      },
      body: 'Ketuk tombol tambah untuk mencatat pengeluaran atau pemasukan pertamamu.',
    );
  }

  // Type leads, category trails, so a type-plus-category filter reads as
  // "Tidak ada transaksi bertipe pengeluaran di Makanan" rather than stranding the type.
  final clauses = <String>[];
  if (filter.tipe case final tipe?) {
    clauses.add('bertipe ${tipe.isIncome ? 'pemasukan' : 'pengeluaran'}');
  }
  if (filter.kategoriId != null) {
    // A deleted category detaches its transactions, so this filter can only ever match nothing.
    // Saying so beats a sentence that stops at "di " with an empty category name.
    clauses.add('di ${kategoriNama ?? 'kategori yang sudah dihapus'}');
  }

  return (
    title: 'Tidak ada transaksi yang cocok',
    body: 'Tidak ada transaksi ${clauses.join(' ')}.',
  );
}
