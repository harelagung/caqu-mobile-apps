import 'package:caqu/core/utils/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(ensureDateFormatting);

  group('groupKeyForDate', () {
    test('zero-pads month and day', () {
      expect(groupKeyForDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(groupKeyForDate(DateTime(2026, 12, 31)), '2026-12-31');
    });

    test('is pure, so the same input always yields the same key', () {
      final date = DateTime(2026, 3, 9, 23, 59, 59);
      expect(groupKeyForDate(date), groupKeyForDate(date));
    });

    test('ignores the time of day', () {
      expect(
        groupKeyForDate(DateTime(2026, 7, 4, 0, 0)),
        groupKeyForDate(DateTime(2026, 7, 4, 23, 59)),
      );
    });
  });

  group('groupLabelForKey', () {
    final now = DateTime(2026, 9, 27, 14, 30);

    test('names today', () {
      expect(groupLabelForKey('2026-09-27', now), 'Hari ini');
    });

    test('names yesterday', () {
      expect(groupLabelForKey('2026-09-26', now), 'Kemarin');
    });

    test('dates anything older', () {
      expect(groupLabelForKey('2026-09-25', now), '25 September 2026');
    });

    test('handles a month boundary for yesterday', () {
      final firstOfMonth = DateTime(2026, 10, 1);
      expect(groupLabelForKey('2026-09-30', firstOfMonth), 'Kemarin');
    });
  });

  group('month boundaries', () {
    test('monthStart is the first of the month at midnight', () {
      expect(monthStart(DateTime(2026, 2, 17, 13, 45)), DateTime(2026, 2));
    });

    test('monthEndExclusive is the first of the next month', () {
      expect(monthEndExclusive(DateTime(2026, 2, 17)), DateTime(2026, 3));
    });

    test('rolls the year over from December', () {
      expect(monthEndExclusive(DateTime(2026, 12, 31)), DateTime(2027, 1));
    });

    test('the range covers every day of a 31 day month', () {
      final start = monthStart(DateTime(2026, 1, 15));
      final end = monthEndExclusive(start);
      final covered = end.difference(start).inDays;
      expect(covered, 31);
    });

    test('the range covers every day of a 30 day month', () {
      final start = monthStart(DateTime(2026, 4, 15));
      expect(monthEndExclusive(start).difference(start).inDays, 30);
    });

    test('the range covers a leap February', () {
      final start = monthStart(DateTime(2028, 2, 10));
      expect(monthEndExclusive(start).difference(start).inDays, 29);
    });
  });

  group('day boundaries', () {
    test('dayStart drops the time', () {
      expect(dayStart(DateTime(2026, 9, 27, 18, 0)), DateTime(2026, 9, 27));
    });

    test('dayEndExclusive rolls the month over', () {
      expect(dayEndExclusive(DateTime(2026, 9, 30)), DateTime(2026, 10));
    });
  });

  group('formatting', () {
    test('short date abbreviates the month', () {
      expect(formatTanggalPendek(DateTime(2026, 9, 2)), '2 Sep 2026');
    });

    test('long date spells the month out', () {
      expect(formatTanggalPanjang(DateTime(2026, 9, 2)), '2 September 2026');
    });

    test('time is 24 hour', () {
      expect(formatWaktu(DateTime(2026, 9, 27, 9, 5)), '09:05');
      expect(formatWaktu(DateTime(2026, 9, 27, 21, 30)), '21:30');
    });

    test('a leap day formats', () {
      expect(formatTanggalPanjang(DateTime(2028, 2, 29)), '29 Februari 2028');
    });
  });

  group('ensureDateFormatting', () {
    test('is safe to await more than once', () async {
      await ensureDateFormatting();
      await ensureDateFormatting();
      expect(formatTanggalPanjang(DateTime(2026, 9, 2)), '2 September 2026');
    });
  });
}
