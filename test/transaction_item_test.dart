import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TransactionItem.tryParse', () {
    test('accepts a valid row', () {
      final item = TransactionItem.tryParse('Indomie', 2, 3500);

      expect(item, isNotNull);
      expect(item!.nama, 'Indomie');
      expect(item.qty, 2);
      expect(item.harga, 3500);
      expect(item.lineTotal, 7000);
    });

    test('trims the name and rejects a blank one', () {
      expect(TransactionItem.tryParse('  Teh  ', 1, 5000)!.nama, 'Teh');
      expect(TransactionItem.tryParse('   ', 1, 5000), isNull);
      expect(TransactionItem.tryParse(null, 1, 5000), isNull);
    });

    test('rejects a bad quantity or price, never the whole result', () {
      expect(TransactionItem.tryParse('A', 0, 1000), isNull);
      expect(TransactionItem.tryParse('A', -1, 1000), isNull);
      expect(TransactionItem.tryParse('A', 1, 0), isNull);
      expect(TransactionItem.tryParse('A', 1, -5), isNull);
      expect(TransactionItem.tryParse('A', 'dua', 1000), isNull);
    });

    test('accepts a digit-string price, separators stripped', () {
      expect(TransactionItem.tryParse('A', 1, '3500')!.harga, 3500);
      expect(TransactionItem.tryParse('A', 1, '3.500')!.harga, 3500);
      expect(TransactionItem.tryParse('A', 1, 'Rp 3.500')!.harga, 3500);
      expect(TransactionItem.tryParse('A', 1, 'Rp'), isNull);
    });
  });

  group('TransactionItem.isFee', () {
    test('defaults to false and survives toDb/fromDb', () {
      const good = TransactionItem(nama: 'Indomie', qty: 2, harga: 3500);
      const fee = TransactionItem(nama: 'Pajak', qty: 1, harga: 1200, isFee: true);

      expect(good.isFee, isFalse);
      expect(good.toDb(1)['is_fee'], 0);
      expect(fee.toDb(1)['is_fee'], 1);
      expect(TransactionItem.fromDb({...good.toDb(1), 'id': 1}).isFee, isFalse);
      expect(TransactionItem.fromDb({...fee.toDb(1), 'id': 2}).isFee, isTrue);
    });
  });

  group('TransactionItem.sum', () {
    test('adds qty times harga, and zero for no rows', () {
      const items = [
        TransactionItem(nama: 'A', qty: 2, harga: 3500),
        TransactionItem(nama: 'B', qty: 1, harga: 5000),
      ];

      expect(TransactionItem.sum(items), 12000);
      expect(TransactionItem.sum(const []), 0);
    });
  });
}
