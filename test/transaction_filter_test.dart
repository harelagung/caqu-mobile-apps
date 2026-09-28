import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:flutter_test/flutter_test.dart';

/// T24. The empty list has to name whatever narrowed it. A bare "no transactions" sitting under
/// three applied filter chips reads as the app having lost the data, which is a different bug and
/// a scarier one. The one sentence is built in `domain/` so it can be pinned here without a widget
/// tree.
void main() {
  final now = DateTime(2026, 9, 27);

  group('emptyListCopy tanpa constraint', () {
    test('menyebut bulan ini', () {
      final copy = emptyListCopy(
        TransactionFilter.forPeriod(TransactionPeriod.bulanIni, now: now),
        now: now,
      );
      expect(copy.title, 'Belum ada transaksi di bulan ini');
    });

    test('menyebut bulan lalu', () {
      final copy = emptyListCopy(
        TransactionFilter.forPeriod(TransactionPeriod.bulanLalu, now: now),
        now: now,
      );
      expect(copy.title, 'Belum ada transaksi di bulan lalu');
    });

    test('semua tidak menyebut periode', () {
      final copy = emptyListCopy(const TransactionFilter(), now: now);
      expect(copy.title, 'Belum ada transaksi');
    });

    test('body menawarkan aksi, bukan penjelasan', () {
      final copy = emptyListCopy(const TransactionFilter(), now: now);
      expect(copy.body, contains('Ketuk tombol tambah'));
    });

    test('periode tidak bocor ke body saat tidak ada constraint lain', () {
      final copy = emptyListCopy(
        TransactionFilter.forPeriod(TransactionPeriod.bulanIni, now: now),
        now: now,
      );
      expect(copy.body, isNot(contains('bulan ini')));
    });
  });

  group('emptyListCopy dengan constraint', () {
    test('kategori saja', () {
      final copy = emptyListCopy(
        const TransactionFilter(kategoriId: 3),
        kategoriNama: 'Makanan',
        now: now,
      );
      expect(copy.body, 'Tidak ada transaksi di Makanan.');
    });

    test('tipe saja', () {
      final copy = emptyListCopy(
        const TransactionFilter(tipe: TransactionType.expense),
        now: now,
      );
      expect(copy.body, 'Tidak ada transaksi bertipe pengeluaran.');
    });

    test('tipe pemasukan memakai kata yang berbeda', () {
      final copy = emptyListCopy(
        const TransactionFilter(tipe: TransactionType.income),
        now: now,
      );
      expect(copy.body, 'Tidak ada transaksi bertipe pemasukan.');
    });

    test('tipe mendahului kategori supaya tidak mengapit', () {
      final copy = emptyListCopy(
        const TransactionFilter(kategoriId: 3, tipe: TransactionType.expense),
        kategoriNama: 'Makanan',
        now: now,
      );
      expect(copy.body, 'Tidak ada transaksi bertipe pengeluaran di Makanan.');
    });

    test('kategori terhapus disebut apa adanya, bukan nama kosong', () {
      final copy = emptyListCopy(const TransactionFilter(kategoriId: 99), now: now);
      expect(copy.body, 'Tidak ada transaksi di kategori yang sudah dihapus.');
    });

    test('periode diabaikan begitu ada constraint lain', () {
      final filter = TransactionFilter.forPeriod(
        TransactionPeriod.bulanIni,
        now: now,
      ).copyWith(kategoriId: 3);
      final copy = emptyListCopy(filter, now: now);
      expect(copy.title, 'Tidak ada transaksi yang cocok');
      expect(copy.body, isNot(contains('bulan ini')));
    });
  });
}
