import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/priority/domain/priority_data.dart';
import 'package:caqu/features/priority/domain/priority_repository.dart';
import 'package:caqu/features/priority/domain/saw_alternative.dart';
import 'package:caqu/features/priority/domain/saw_calculator.dart';

const _transaksi = 'transaksi';

class PriorityRepositorySqflite implements PriorityRepository {
  PriorityRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<PriorityData> forMonth(DateTime month) async {
    final start = monthStart(month);
    final end = monthEndExclusive(month);
    final previousStart = DateTime(start.year, start.month - 1);
    final previousEnd = start;

    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        k.id AS kategori_id,
        coalesce(k.nama, 'Tanpa Kategori') AS nama,
        coalesce(k.icon_code, 0) AS icon_code,
        coalesce(k.color_value, 0) AS color_value,
        coalesce(k.tingkat_kebutuhan, 3) AS necessity,
        SUM(t.nominal) AS total,
        COUNT(*) AS frekuensi
      FROM $_transaksi t
      LEFT JOIN kategori k ON k.id = t.kategori_id
      WHERE t.tipe = 'expense'
        AND t.tanggal >= ?
        AND t.tanggal <  ?
      GROUP BY k.id
      ORDER BY total DESC
      ''',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );

    final previousRows = await db.rawQuery(
      '''
      SELECT t.kategori_id AS kategori_id, COALESCE(SUM(t.nominal), 0) AS total
      FROM $_transaksi t
      WHERE t.tipe = 'expense'
        AND t.tanggal >= ?
        AND t.tanggal <  ?
      GROUP BY t.kategori_id
      ''',
      [previousStart.millisecondsSinceEpoch, previousEnd.millisecondsSinceEpoch],
    );

    final previousByCategory = <int?, int>{
      for (final row in previousRows) row['kategori_id'] as int?: row['total']! as int,
    };
    final hasPreviousMonthData = previousRows.isNotEmpty;
    final previousTotal = previousByCategory.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );

    final alternatives = [
      for (final row in rows)
        SawAlternative(
          name: row['nama']! as String,
          iconCode: row['icon_code']! as int,
          colorValue: row['color_value']! as int,
          expense: row['total']! as int,
          previousExpense: hasPreviousMonthData
              ? previousByCategory[row['kategori_id'] as int?] ?? 0
              : null,
          frequency: row['frekuensi']! as int,
          necessity: row['necessity']! as int,
        ),
    ];
    final totalExpense = alternatives.fold<int>(0, (sum, row) => sum + row.expense);

    return PriorityData(
      month: start,
      totalExpense: totalExpense,
      previousTotalExpense: previousTotal,
      hasPreviousMonthData: hasPreviousMonthData,
      results: SawCalculator.rank(alternatives, totalExpense: totalExpense),
    );
  }
}
