import 'dart:io';

import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/db/seed_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_db.dart';

void main() {
  late AppDatabase appDatabase;
  late Database db;

  setUp(() async {
    appDatabase = await openTestDatabase();
    db = await appDatabase.database;
  });

  tearDown(() => appDatabase.close());

  Future<void> openDemoDatabase() async {
    await appDatabase.close();
    appDatabase = await openTestDatabase(withSamples: true);
    db = await appDatabase.database;
  }

  group('schema', () {
    test('creates all three tables', () async {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name IN ('kategori','dompet','transaksi')",
      );
      expect(rows.map((r) => r['name']).toSet(), {'kategori', 'dompet', 'transaksi'});
    });

    test('transaksi columns match DATABASE.md 2', () async {
      final info = await db.rawQuery('PRAGMA table_info(transaksi)');
      expect(
        {for (final row in info) row['name'] as String: row['type'] as String},
        {
          'id': 'INTEGER',
          'judul': 'TEXT',
          'nominal': 'INTEGER',
          'tipe': 'TEXT',
          'kategori_id': 'INTEGER',
          'dompet_id': 'INTEGER',
          'tanggal': 'INTEGER',
          'catatan': 'TEXT',
          'created_at': 'INTEGER',
        },
      );
    });

    test('id is AUTOINCREMENT, which is what makes undo work', () async {
      final ddl = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE name='transaksi'",
      );
      expect((ddl.first['sql'] as String).toUpperCase(), contains('AUTOINCREMENT'));
    });

    test('creates the four indexes, with the date one descending', () async {
      final rows = await db.rawQuery('PRAGMA index_list(transaksi)');
      expect(
        rows.map((r) => r['name'] as String).toSet(),
        containsAll([
          'idx_transaksi_tanggal',
          'idx_transaksi_kategori',
          'idx_transaksi_dompet',
          'idx_transaksi_tipe',
        ]),
      );
      final ddl = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE name='idx_transaksi_tanggal'",
      );
      expect((ddl.first['sql'] as String).toUpperCase(), contains('DESC'));
    });

    test('enables foreign keys, without which SET NULL never fires', () async {
      final rows = await db.rawQuery('PRAGMA foreign_keys');
      expect(rows.first.values.first, 1);
    });

    test('UNIQUE on kategori.nama is backed by an index', () async {
      final rows = await db.rawQuery('PRAGMA index_list(kategori)');
      expect(rows.where((r) => r['unique'] == 1), isNotEmpty);
    });
  });

  group('constraints', () {
    test('rejects a nominal of zero', () {
      expect(
        () => db.insert('transaksi', {
          'judul': 'x',
          'nominal': 0,
          'tipe': 'expense',
          'tanggal': 1,
          'created_at': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rejects a tipe outside expense and income', () {
      expect(
        () => db.insert('transaksi', {
          'judul': 'x',
          'nominal': 100,
          'tipe': 'transfer',
          'tanggal': 1,
          'created_at': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rejects a duplicate category name', () {
      expect(
        () => db.insert('kategori', {
          'nama': 'Makanan',
          'icon_code': 0,
          'color_value': 0,
          'created_at': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('soft detach', () {
    setUp(openDemoDatabase);

    test('deleting a category detaches rather than deletes', () async {
      final kategoriId =
          (await db.query(
                'kategori',
                where: 'nama = ?',
                whereArgs: ['Makanan'],
              )).first['id']
              as int;
      final before = await _count(
        db,
        'transaksi',
        where: 'kategori_id = ?',
        whereArgs: [kategoriId],
      );
      expect(before, greaterThan(0));
      // The seeded income carries no category, so this count is not zero before the delete and
      // cannot be compared against `before` directly.
      final nullsBefore = await _count(db, 'transaksi', where: 'kategori_id IS NULL');

      await db.delete('kategori', where: 'id = ?', whereArgs: [kategoriId]);

      expect(
        await _count(db, 'transaksi', where: 'kategori_id = ?', whereArgs: [kategoriId]),
        0,
      );
      expect(
        await _count(db, 'transaksi', where: 'kategori_id IS NULL'),
        nullsBefore + before,
        reason: 'the transactions must survive, detached rather than deleted',
      );
    });

    test('total transaction count is unchanged after a category delete', () async {
      final before = await _count(db, 'transaksi');
      final kategoriId =
          (await db.query(
                'kategori',
                where: 'nama = ?',
                whereArgs: ['Tagihan'],
              )).first['id']
              as int;
      await db.delete('kategori', where: 'id = ?', whereArgs: [kategoriId]);
      expect(await _count(db, 'transaksi'), before);
    });
  });

  group('seed', () {
    test('creates the seeded categories and one wallet, but no transactions', () async {
      expect(await _count(db, 'kategori'), seedCategories.length);
      expect(await _count(db, 'dompet'), 1);
      expect(await _count(db, 'transaksi'), 0);
    });

    test('every seeded category has a necessity score between 1 and 5', () async {
      final rows = await db.query('kategori');
      expect(rows, hasLength(seedCategories.length));
      expect(
        rows.every((row) {
          final value = row['tingkat_kebutuhan'] as int;
          return value >= 1 && value <= 5;
        }),
        isTrue,
      );
    });

    group('demo samples', () {
      setUp(openDemoDatabase);

      test('includeDemoData inserts every sample transaction', () async {
        expect(await _count(db, 'transaksi'), seedTransactions.length);
      });

      test('no sample points at a missing category', () async {
        expect(
          await _count(
            db,
            'transaksi',
            where:
                'kategori_id IS NOT NULL '
                'AND kategori_id NOT IN (SELECT id FROM kategori)',
          ),
          0,
        );
      });

      test('samples span three months, so C2 has a previous period', () async {
        final rows = await db.rawQuery(
          "SELECT DISTINCT strftime('%Y-%m', tanggal/1000, 'unixepoch', 'localtime') AS m "
          'FROM transaksi',
        );
        expect(rows, hasLength(3));
      });

      test('each demo month earns five million and leaves a realistic surplus', () async {
        final rows = await db.rawQuery(
          "SELECT strftime('%Y-%m', tanggal/1000, 'unixepoch', 'localtime') AS m, "
          "SUM(CASE WHEN tipe = 'income' THEN nominal ELSE 0 END) AS income, "
          "SUM(CASE WHEN tipe = 'expense' THEN nominal ELSE 0 END) AS expense "
          'FROM transaksi GROUP BY m ORDER BY m',
        );

        expect(rows, hasLength(3));
        for (final row in rows) {
          final income = row['income']! as int;
          final expense = row['expense']! as int;
          expect(income, 5000000, reason: '${row['m']} salary');
          expect(expense, lessThan(income), reason: '${row['m']} must not overspend');
          expect(
            income - expense,
            inInclusiveRange(500000, 1000000),
            reason: '${row['m']} surplus',
          );
        }
      });

      test('all sample amounts are positive, as the CHECK requires', () async {
        expect(await _count(db, 'transaksi', where: 'nominal <= 0'), 0);
      });
    });
  });

  group('clearAllData', () {
    setUp(openDemoDatabase);

    test('empties transactions and the wallet, keeps the seeded categories', () async {
      await appDatabase.clearAllData();

      expect(await _count(db, 'transaksi'), 0);
      expect(await _count(db, 'dompet'), 0);
      expect(await _count(db, 'kategori'), seedCategories.length);
    });

    test('the survivors are the seeded categories, matched by name', () async {
      await appDatabase.clearAllData();

      final rows = await db.query('kategori', columns: ['nama']);
      expect(rows.map((row) => row['nama'] as String).toSet(), {
        for (final category in seedCategories) category.nama,
      });
    });

    test('a category the user created goes, the seeded ones stay', () async {
      await db.insert('kategori', {
        'nama': 'Kopi',
        'icon_code': 0,
        'color_value': 0,
        'created_at': 1,
      });

      await appDatabase.clearAllData();

      final rows = await db.query('kategori', columns: ['nama']);
      expect(rows.map((row) => row['nama']), isNot(contains('Kopi')));
      expect(rows, hasLength(seedCategories.length));
    });

    test('a seeded category the user renamed is no longer recognised as seed', () async {
      await db.update(
        'kategori',
        {'nama': 'Makan Siang'},
        where: 'nama = ?',
        whereArgs: ['Makanan'],
      );

      await appDatabase.clearAllData();

      final rows = await db.query('kategori', columns: ['nama']);
      expect(rows.map((row) => row['nama']), isNot(contains('Makan Siang')));
    });

    test('a second call changes nothing and never re-seeds', () async {
      await appDatabase.clearAllData();
      await appDatabase.clearAllData();

      expect(await _count(db, 'transaksi'), 0);
      expect(await _count(db, 'dompet'), 0);
      expect(await _count(db, 'kategori'), seedCategories.length);
    });

    test('a failure part way through leaves nothing half-deleted', () async {
      await db.insert('kategori', {
        'nama': 'Makan Siang',
        'icon_code': 1,
        'color_value': 0xFF112233,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      await db.execute('''
        CREATE TRIGGER blokir_dompet BEFORE DELETE ON dompet
        BEGIN
          SELECT RAISE(ABORT, 'dompet is in use');
        END
      ''');

      // The trigger fires on the last of the three DELETEs, so the transaksi and kategori rows are
      // already gone by the time it aborts. Without the transaction wrapper they would stay gone.
      await expectLater(appDatabase.clearAllData(), throwsA(isA<DatabaseException>()));

      expect(
        await _count(db, 'transaksi'),
        seedTransactions.length,
        reason: 'the sample rows must be back',
      );
      expect(await _count(db, 'dompet'), 1, reason: 'the wallet was never removed');
      expect(
        await _count(db, 'kategori'),
        seedCategories.length + 1,
        reason: 'the user category must be back',
      );
    });

    test('the failure is not a partial state a second call can finish', () async {
      await db.execute('''
        CREATE TRIGGER blokir_dompet BEFORE DELETE ON dompet
        BEGIN
          SELECT RAISE(ABORT, 'dompet is in use');
        END
      ''');

      await expectLater(appDatabase.clearAllData(), throwsA(isA<DatabaseException>()));
      await db.execute('DROP TRIGGER blokir_dompet');
      await appDatabase.clearAllData();

      expect(await _count(db, 'transaksi'), 0);
      expect(await _count(db, 'dompet'), 0);
      expect(await _count(db, 'kategori'), seedCategories.length);
    });
  });

  group('migration', () {
    test('a version 1 database gains idx_transaksi_dompet and keeps its rows', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_migrate_test');
      final path = '${dir.path}/v1.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      // Written by hand at version 1 rather than by opening the app: an `AppDatabase` opened now
      // creates at the current version, so there would be no `onUpgrade` to exercise.
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute(createKategoriTable);
            await db.execute(createDompetTable);
            await db.execute(createTransaksiTable);
            for (final statement in createIndexes) {
              if (!statement.contains('dompet')) await db.execute(statement);
            }
          },
        ),
      );
      await legacy.insert('transaksi', {
        'judul': 'row lama',
        'nominal': 1000,
        'tipe': 'expense',
        'kategori_id': null,
        'dompet_id': null,
        'tanggal': 1,
        'created_at': 1,
      });
      await legacy.close();

      final migrated = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      final db = await migrated.database;
      addTearDown(migrated.close);

      final indexes = await db.rawQuery('PRAGMA index_list(transaksi)');
      expect(indexes.map((r) => r['name'] as String), contains('idx_transaksi_dompet'));
      expect(
        await _count(db, 'transaksi', where: 'judul = ?', whereArgs: ['row lama']),
        1,
        reason: 'an additive index must not cost a row',
      );
    });

    test('a version 1 database that already has the index still opens', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_migrate_test');
      final path = '${dir.path}/v1_preindexed.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      // The state a released build left on real devices: the index shipped inside `createIndexes`
      // while the schema version was still 1, so the index landed and the bump did not. A plain
      // CREATE aborts the whole open, and the root then sits on its splash forever.
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute(createKategoriTable);
            await db.execute(createDompetTable);
            await db.execute(createTransaksiTable);
            for (final statement in createIndexes) {
              await db.execute(statement);
            }
          },
        ),
      );
      await legacy.close();

      final migrated = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      addTearDown(migrated.close);

      await expectLater(migrated.database, completes);
      final indexes = await (await migrated.database).rawQuery(
        'PRAGMA index_list(transaksi)',
      );
      expect(
        indexes.where((r) => r['name'] == 'idx_transaksi_dompet'),
        hasLength(1),
        reason: 'the upgrade must not leave a duplicate behind',
      );
    });

    test('a version 2 database gains transaksi_item and keeps its rows', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_migrate_test');
      final path = '${dir.path}/v2.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      // Written by hand at version 2: the item table and its index did not exist yet.
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute(createKategoriTable);
            await db.execute(createDompetTable);
            await db.execute(createTransaksiTable);
            for (final statement in createIndexes) {
              await db.execute(statement);
            }
          },
        ),
      );
      await legacy.insert('transaksi', {
        'judul': 'row lama',
        'nominal': 1000,
        'tipe': 'expense',
        'kategori_id': null,
        'dompet_id': null,
        'tanggal': 1,
        'created_at': 1,
      });
      await legacy.close();

      final migrated = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      final db = await migrated.database;
      addTearDown(migrated.close);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'transaksi_item'",
      );
      expect(tables, hasLength(1));
      final indexes = await db.rawQuery('PRAGMA index_list(transaksi_item)');
      expect(indexes.map((r) => r['name'] as String), contains('idx_item_transaksi'));
      expect(
        await _count(db, 'transaksi', where: 'judul = ?', whereArgs: ['row lama']),
        1,
        reason: 'an additive table must not cost a row',
      );
      expect(await _count(db, 'transaksi_item'), 0);
    });

    test('a version 3 database gains is_fee and keeps its items', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_migrate_test');
      final path = '${dir.path}/v3.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      // Written by hand at version 3: `transaksi_item` exists, but without `is_fee`.
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute(createKategoriTable);
            await db.execute(createDompetTable);
            await db.execute(createTransaksiTable);
            await db.execute('''
CREATE TABLE transaksi_item (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_id INTEGER NOT NULL REFERENCES transaksi(id) ON DELETE CASCADE,
  nama         TEXT    NOT NULL,
  qty          INTEGER NOT NULL CHECK (qty > 0),
  harga        INTEGER NOT NULL CHECK (harga > 0)
)''');
            await db.execute(
              'CREATE INDEX idx_item_transaksi ON transaksi_item(transaksi_id)',
            );
          },
        ),
      );
      await legacy.insert('transaksi', {
        'judul': 'row lama',
        'nominal': 1000,
        'tipe': 'expense',
        'kategori_id': null,
        'dompet_id': null,
        'tanggal': 1,
        'created_at': 1,
      });
      final transaksiId = (await legacy.query('transaksi')).first['id'] as int;
      await legacy.insert('transaksi_item', {
        'transaksi_id': transaksiId,
        'nama': 'Indomie',
        'qty': 2,
        'harga': 3500,
      });
      await legacy.close();

      final migrated = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      final db = await migrated.database;
      addTearDown(migrated.close);

      final info = await db.rawQuery('PRAGMA table_info(transaksi_item)');
      expect(info.map((r) => r['name']), contains('is_fee'));
      final rows = await db.query('transaksi_item');
      expect(rows, hasLength(1), reason: 'an additive column must not cost a row');
      expect(rows.first['is_fee'], 0, reason: 'an existing item is a good, not a fee');
    });

    test(
      'a version 4 database gains tingkat_kebutuhan and backfills seed names',
      () async {
        final dir = await Directory.systemTemp.createTemp('caqu_migrate_test');
        final path = '${dir.path}/v4.db';
        addTearDown(() async {
          await dir.delete(recursive: true);
        });

        // Written by hand at version 4: the category table has no necessity column yet.
        final legacy = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 4,
            onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
            onCreate: (db, version) async {
              await db.execute('''
CREATE TABLE kategori (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  nama        TEXT    NOT NULL COLLATE NOCASE UNIQUE,
  icon_code   INTEGER NOT NULL,
  color_value INTEGER NOT NULL,
  created_at  INTEGER NOT NULL
)''');
              await db.execute(createDompetTable);
              await db.execute(createTransaksiTable);
              await db.execute(createTransaksiItemTable);
              for (final statement in createIndexes) {
                await db.execute(statement);
              }
              await db.execute(
                'CREATE INDEX idx_item_transaksi ON transaksi_item(transaksi_id)',
              );
            },
          ),
        );
        await legacy.insert('kategori', {
          'nama': 'Makanan',
          'icon_code': 1,
          'color_value': 1,
          'created_at': 1,
        });
        await legacy.insert('kategori', {
          'nama': 'Milik Sendiri',
          'icon_code': 2,
          'color_value': 2,
          'created_at': 1,
        });
        await legacy.close();

        final migrated = AppDatabase(
          databaseFactoryOverride: databaseFactoryFfi,
          pathOverride: path,
        );
        final db = await migrated.database;
        addTearDown(migrated.close);

        final info = await db.rawQuery('PRAGMA table_info(kategori)');
        expect(info.map((r) => r['name']), contains('tingkat_kebutuhan'));

        final rows = await db.query('kategori');
        expect(rows, hasLength(2), reason: 'the migration must not cost a category');
        final byName = {for (final row in rows) row['nama'] as String: row};
        expect(
          byName['Makanan']!['tingkat_kebutuhan'],
          5,
          reason: 'a seeded name gets its questionnaire score back',
        );
        expect(
          byName['Milik Sendiri']!['tingkat_kebutuhan'],
          3,
          reason: 'a user category stays at the default',
        );
      },
    );
  });

  group('reopening', () {
    test('does not re-seed demo data into an existing database', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_db_test');
      final path = '${dir.path}/reopen.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      final first = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
        includeDemoData: true,
      );
      expect(await _count(await first.database, 'transaksi'), seedTransactions.length);
      await first.close();

      final second = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
        includeDemoData: true,
      );
      expect(
        await _count(await second.database, 'transaksi'),
        seedTransactions.length,
        reason: 'the seed runs in onCreate only',
      );
      await second.close();
    });

    test('a default database stays at zero transactions after reopening', () async {
      final dir = await Directory.systemTemp.createTemp('caqu_db_test');
      final path = '${dir.path}/reopen_empty.db';
      addTearDown(() async {
        await dir.delete(recursive: true);
      });

      final first = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      expect(await _count(await first.database, 'transaksi'), 0);
      await first.close();

      final second = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        pathOverride: path,
      );
      expect(await _count(await second.database, 'transaksi'), 0);
      await second.close();
    });
  });
}

Future<int> _count(
  DatabaseExecutor db,
  String table, {
  String? where,
  List<Object?>? whereArgs,
}) async {
  final rows = await db.rawQuery(
    'SELECT COUNT(*) AS c FROM $table${where == null ? '' : ' WHERE $where'}',
    whereArgs ?? [],
  );
  return rows.first['c'] as int;
}
