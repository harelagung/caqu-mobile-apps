import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'seed_data.dart';

/// Schema version. Bump when `DATABASE.md` gains a version, and add the matching `case` to
/// `_migrate` at the same time.
const schemaVersion = 5;

const bool _demoDataFlag = bool.fromEnvironment('CAQU_DEMO_DATA');

const _kategoriTable = 'kategori';
const _dompetTable = 'dompet';
const _transaksiTable = 'transaksi';
const _transaksiItemTable = 'transaksi_item';

const createKategoriTable =
    '''
CREATE TABLE $_kategoriTable (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  nama               TEXT    NOT NULL COLLATE NOCASE UNIQUE,
  icon_code          INTEGER NOT NULL,
  color_value        INTEGER NOT NULL,
  created_at         INTEGER NOT NULL,
  tingkat_kebutuhan  INTEGER NOT NULL DEFAULT 3
                     CHECK (tingkat_kebutuhan BETWEEN 1 AND 5)
)''';

const createDompetTable =
    '''
CREATE TABLE $_dompetTable (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  nama       TEXT    NOT NULL,
  saldo      INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
)''';

const createTransaksiTable =
    '''
CREATE TABLE $_transaksiTable (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  judul       TEXT    NOT NULL,
  nominal     INTEGER NOT NULL CHECK (nominal > 0),
  tipe        TEXT    NOT NULL CHECK (tipe IN ('expense','income')),
  kategori_id INTEGER NULL REFERENCES $_kategoriTable(id) ON DELETE SET NULL,
  dompet_id   INTEGER NULL REFERENCES $_dompetTable(id)   ON DELETE SET NULL,
  tanggal     INTEGER NOT NULL,
  catatan     TEXT    NULL,
  created_at  INTEGER NOT NULL
)''';

const createTransaksiItemTable =
    '''
CREATE TABLE $_transaksiItemTable (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_id INTEGER NOT NULL REFERENCES $_transaksiTable(id) ON DELETE CASCADE,
  nama         TEXT    NOT NULL,
  qty          INTEGER NOT NULL CHECK (qty > 0),
  harga        INTEGER NOT NULL CHECK (harga > 0),
  is_fee       INTEGER NOT NULL DEFAULT 0
)''';

// The version 3 shape, without `is_fee`: `case 2` must rebuild the table as it was then,
// because `case 3` adds the column next. Creating the v4 shape here would make that ALTER
// fail with a duplicate column.
const _createTransaksiItemTableV3 =
    '''
CREATE TABLE $_transaksiItemTable (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_id INTEGER NOT NULL REFERENCES $_transaksiTable(id) ON DELETE CASCADE,
  nama         TEXT    NOT NULL,
  qty          INTEGER NOT NULL CHECK (qty > 0),
  harga        INTEGER NOT NULL CHECK (harga > 0)
)''';

const _indexTanggal =
    'CREATE INDEX idx_transaksi_tanggal  ON $_transaksiTable(tanggal DESC)';
const _indexKategori =
    'CREATE INDEX idx_transaksi_kategori ON $_transaksiTable(kategori_id)';
// IF NOT EXISTS because the version bump and the index did not land in the same build. A v1
// database from that window already has this index, and a plain CREATE aborts the whole open.
const _indexDompet =
    'CREATE INDEX IF NOT EXISTS idx_transaksi_dompet   ON $_transaksiTable(dompet_id)';
const _indexTipe = 'CREATE INDEX idx_transaksi_tipe     ON $_transaksiTable(tipe)';
const _indexItem =
    'CREATE INDEX idx_item_transaksi ON $_transaksiItemTable(transaksi_id)';

const _addItemIsFee =
    'ALTER TABLE $_transaksiItemTable ADD COLUMN is_fee INTEGER NOT NULL DEFAULT 0';

const _addKategoriTingkatKebutuhan =
    'ALTER TABLE $_kategoriTable ADD COLUMN tingkat_kebutuhan INTEGER NOT NULL '
    'DEFAULT 3 CHECK (tingkat_kebutuhan BETWEEN 1 AND 5)';

const createIndexes = [_indexTanggal, _indexKategori, _indexDompet, _indexTipe];

/// One handle for the process lifetime. `sqflite` serialises access internally, so a second
/// handle would be a second connection with its own transaction scope.
class AppDatabase {
  AppDatabase({this.databaseFactoryOverride, this.pathOverride, bool? includeDemoData})
    : includeDemoData = includeDemoData ?? _demoDataFlag;

  final DatabaseFactory? databaseFactoryOverride;

  /// Overrides the resolved database path. Tests pass `inMemoryDatabasePath` so each case gets a
  /// fresh database, or a temp file path when a case needs to close and reopen the same one.
  final String? pathOverride;

  /// Whether `onCreate` also inserts the demo transactions. Defaults to the `CAQU_DEMO_DATA`
  /// build flag, which is off unless `--dart-define=CAQU_DEMO_DATA=true` is passed.
  final bool includeDemoData;

  Database? _db;
  Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    return _opening ??= _open();
  }

  Future<Database> _open() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final path = pathOverride ?? p.join(await factory.getDatabasesPath(), 'caqu.db');
    final opened = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute(createKategoriTable);
          await db.execute(createDompetTable);
          await db.execute(createTransaksiTable);
          await db.execute(createTransaksiItemTable);
          for (final statement in createIndexes) {
            await db.execute(statement);
          }
          await db.execute(_indexItem);
          await db.transaction(
            (txn) => seedDatabase(txn, includeSamples: includeDemoData),
          );
        },
        onUpgrade: _migrate,
      ),
    );
    _db = opened;
    _opening = null;
    return opened;
  }

  /// Backs "Hapus Semua Data". Leaves the seeded categories in place, so the button removes a
  /// history rather than undoing the install. Nothing is re-seeded afterwards: see DATABASE.md 6.
  ///
  /// The seeded categories are matched by name against [seedCategories] rather than by id, so the
  /// guard cannot drift from the list that seeded the rows.
  Future<void> clearAllData() async {
    final db = await database;
    final placeholders = List.filled(seedCategories.length, '?').join(', ');
    await db.transaction((txn) async {
      await txn.delete(_transaksiTable);
      await txn.delete(
        _kategoriTable,
        where: 'nama NOT IN ($placeholders)',
        whereArgs: [for (final category in seedCategories) category.nama],
      );
      await txn.delete(_dompetTable);
    });
  }

  /// `DATABASE.md` §7. A `case` per version rather than an `if (oldVersion < n)` chain, so the
  /// order the versions were introduced stays readable.
  Future<void> _migrate(Database db, int oldVersion, int newVersion) async {
    switch (oldVersion) {
      case 1:
        await db.execute(_indexDompet);
        continue v2;
      v2:
      case 2:
        await db.execute(_createTransaksiItemTableV3);
        await db.execute(_indexItem);
        continue v3;
      v3:
      case 3:
        await db.execute(_addItemIsFee);
        continue v4;
      v4:
      case 4:
        await _addKategoriNecessity(db);
        break;
    }
  }

  /// Column first, then the backfill. The column check is the same guard as `_indexDompet`:
  /// a hand-built v4 database in a test may already carry the column, and a plain `ALTER` would
  /// abort the open. A real v4 database never does.
  Future<void> _addKategoriNecessity(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_kategoriTable)');
    final hasColumn = columns.any((row) => row['name'] == 'tingkat_kebutuhan');
    if (!hasColumn) await db.execute(_addKategoriTingkatKebutuhan);

    for (final category in seedCategories) {
      await db.update(
        _kategoriTable,
        {'tingkat_kebutuhan': category.necessity},
        where: 'nama = ?',
        whereArgs: [category.nama],
      );
    }
  }

  /// Closes the handle. For tests, which open and discard many databases in one process.
  Future<void> close() async {
    await _db?.close();
    _db = null;
    _opening = null;
  }
}
