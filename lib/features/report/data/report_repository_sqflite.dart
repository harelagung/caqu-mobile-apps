import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/domain/report_repository.dart';
import 'package:caqu/features/report/domain/wallet_breakdown.dart';
import 'package:caqu/features/transaction/domain/monthly_summary.dart';

const _transaksi = 'transaksi';

class ReportRepositorySqflite implements ReportRepository {
  ReportRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<MonthlySummary> monthlySummary({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN tipe = 'expense' THEN nominal ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN tipe = 'income'  THEN nominal ELSE 0 END), 0) AS total_income
      FROM $_transaksi
      WHERE tanggal >= ? AND tanggal < ?
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    final row = rows.first;
    return MonthlySummary(
      totalExpense: row['total_expense']! as int,
      totalIncome: row['total_income']! as int,
    );
  }

  @override
  Future<List<CategoryBreakdown>> categoryBreakdown({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        k.id AS kategori_id,
        coalesce(k.nama, 'Tanpa Kategori') AS nama,
        coalesce(k.icon_code, 0) AS icon_code,
        coalesce(k.color_value, 0) AS color_value,
        COALESCE(SUM(t.nominal), 0) AS total
      FROM $_transaksi t
      LEFT JOIN kategori k ON k.id = t.kategori_id
      WHERE t.tipe = 'expense'
        AND t.tanggal >= ?
        AND t.tanggal <  ?
      GROUP BY k.id
      ORDER BY total DESC
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return [
      for (final row in rows)
        CategoryBreakdown(
          kategoriId: row['kategori_id'] as int?,
          nama: row['nama']! as String,
          iconCode: row['icon_code']! as int,
          colorValue: row['color_value']! as int,
          total: row['total']! as int,
        ),
    ];
  }

  @override
  Future<List<WalletBreakdown>> incomeByWallet({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        d.id AS dompet_id,
        coalesce(d.nama, 'Tanpa dompet') AS nama,
        COALESCE(SUM(t.nominal), 0) AS total
      FROM $_transaksi t
      LEFT JOIN dompet d ON d.id = t.dompet_id
      WHERE t.tipe = 'income'
        AND t.tanggal >= ?
        AND t.tanggal <  ?
      GROUP BY d.id
      ORDER BY total DESC
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return [
      for (final row in rows)
        WalletBreakdown(
          dompetId: row['dompet_id'] as int?,
          nama: row['nama']! as String,
          total: row['total']! as int,
        ),
    ];
  }

  @override
  Future<int> balance() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE -nominal END), 0) AS balance
      FROM $_transaksi
      ''');
    return rows.first['balance']! as int;
  }
}
