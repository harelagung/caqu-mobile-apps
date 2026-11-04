# DATABASE.md — Caqu

> **Source of truth for the schema.** The DDL here is what `lib/core/db/app_database.dart`
> implements. `PRD.md` §6 states *what* the data means; this file states *how it is stored and
> why*. If the two ever disagree, this file wins and `PRD.md` is the bug.
>
> `sqflite` / SQLite. No ORM, no code generation, no schema builder. The DDL below is
> hand-written and versioned as text.

---

## 1. ERD

```
┌───────────────────────┐              ┌───────────────────────┐
│       kategori        │              │        dompet         │
├───────────────────────┤              ├───────────────────────┤
│ id           PK  AI   │              │ id           PK  AI   │
│ nama   UNIQUE NOCASE   │              │ nama                  │
│ icon_code             │              │ saldo                 │
│ color_value           │              │ created_at            │
│ created_at            │              │                       │
│ tingkat_kebutuhan     │              │                       │
└───────────┬───────────┘              └───────────────────────┘                            ▲
            │                                        │
            │ 0..N                                   │ 0..N
            │ ON DELETE SET NULL                     │ ON DELETE SET NULL
            │                                        │
            │ 1                                      │ 1
            │                                        │
   ┌────────┴────────────────────────────────────────┴────────┐
   │                        transaksi                          │
   ├───────────────────────────────────────────────────────────┤
   │ id             PK  AI                                    │
   │ judul          TEXT          NOT NULL                     │
   │ nominal        INTEGER       NOT NULL  CHECK (> 0)       │
   │ tipe           TEXT          NOT NULL  CHECK (expense |  │
   │                                        income)            │
   │ kategori_id    INTEGER NULL  FK ──▶ kategori.id          │
   │ dompet_id      INTEGER NULL  FK ──▶ dompet.id            │
   │ tanggal        INTEGER       NOT NULL                     │
   │ catatan        TEXT    NULL                               │
   │ created_at     INTEGER       NOT NULL                     │
   └───────────────────────────┬───────────────────────────────┘
                               │
                               │ 1
                               │
                               │ 0..N
                               │ ON DELETE CASCADE
                               │
                      ┌────────┴────────┐
                      │ transaksi_item  │
                      ├─────────────────┤
                      │ id         PK AI│
                      │ transaksi_id FK│
                      │ nama  NOT NULL  │
                      │ qty   CHECK (>0)│
                      │ harga CHECK (>0)│
                      │ is_fee DEFAULT 0│
                      └─────────────────┘

   legend:  PK = primary key · AI = AUTOINCREMENT · FK = foreign key
           "0..N" on the child side = optional, many
           "1"   on the parent side = required, exactly one
```

There is no join table because there is no many-to-many relationship. A transaction has
at most one category and at most one wallet; a category and a wallet each have many
transactions. Adding a many-to-many later means a new table, not a re-reading of this one.

Both foreign keys are drawn as optional because both are nullable in the schema, and for `dompet`
that is the honest reading: a wallet delete and a pre-picker transaction both leave a null. The
form requires one anyway (§3), and the difference between the two is where the correctness rules
are written.

`transaksi_item` is the receipt line-item list: one row per `{"name", "qty", "price"}` the scan
read, edited by the user before save, shown read-only on the detail screen. `is_fee` marks the one
row a scan returned as a lump-sum tax with no quantity. Its foreign key is `ON DELETE CASCADE`,
not `SET NULL` like the other two: an item without its transaction is meaningless, so deleting the
transaction deletes its items in the same statement. The undo snapshot therefore carries the items
as well as the row (§5.7).

---

## 2. DDL

```sql
CREATE TABLE kategori (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  nama               TEXT    NOT NULL COLLATE NOCASE UNIQUE,
  icon_code          INTEGER NOT NULL,
  color_value        INTEGER NOT NULL,
  created_at         INTEGER NOT NULL,
  tingkat_kebutuhan  INTEGER NOT NULL DEFAULT 3
                     CHECK (tingkat_kebutuhan BETWEEN 1 AND 5)
);

CREATE TABLE dompet (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  nama       TEXT    NOT NULL,
  saldo      INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
);

CREATE TABLE transaksi (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  judul       TEXT    NOT NULL,
  nominal     INTEGER NOT NULL CHECK (nominal > 0),
  tipe        TEXT    NOT NULL CHECK (tipe IN ('expense', 'income')),
  kategori_id INTEGER NULL REFERENCES kategori(id) ON DELETE SET NULL,
  dompet_id   INTEGER NULL REFERENCES dompet(id)   ON DELETE SET NULL,
  tanggal     INTEGER NOT NULL,
  catatan     TEXT    NULL,
  created_at  INTEGER NOT NULL
);

CREATE INDEX idx_transaksi_tanggal  ON transaksi(tanggal DESC);
CREATE INDEX idx_transaksi_kategori ON transaksi(kategori_id);
CREATE INDEX idx_transaksi_dompet   ON transaksi(dompet_id);
CREATE INDEX idx_transaksi_tipe     ON transaksi(tipe);

CREATE TABLE transaksi_item (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_id INTEGER NOT NULL REFERENCES transaksi(id) ON DELETE CASCADE,
  nama         TEXT    NOT NULL,
  qty          INTEGER NOT NULL CHECK (qty > 0),
  harga        INTEGER NOT NULL CHECK (harga > 0),
  is_fee       INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX idx_item_transaksi ON transaksi_item(transaksi_id);
```

Written in the order above: parents first, child second, indexes last. `AUTOINCREMENT` rather
than the implicit `INTEGER PRIMARY KEY` so a deleted id is never reused — which matters here
specifically because undo restores a deleted transaction and needs the original id back. With a
plain `INTEGER PRIMARY KEY`, a delete-then-restore cycle can hand the same id to a different
row.

---

## 3. Column rationale

The columns whose reason is not visible in the DDL.

### `nominal INTEGER CHECK (nominal > 0)`

Rupiah has no subunit in how people actually record spending — nobody logs "Rp 45.000,50".
So `INTEGER` loses nothing and buys exact arithmetic, no float drift, and the ability to `SUM`
in SQL. A formatted string would make every aggregate a string operation and make
`ORDER BY nominal` sort lexicographically: "Rp 9.000" would sort above "Rp 45.000".

The `CHECK (> 0)` is a **schema-level trust boundary**. The form already rejects zero, but
`USD-3` in the PRD puts validation at every boundary, and the database is a boundary. A
repository bug that writes a zero is caught by the database rather than surfacing three screens
later as a summary that disagrees with the list.

`nominal` is always positive. Direction is carried by `tipe`, never by a negative number. One
way to say "this is money going out", not two.

### `tipe TEXT CHECK (tipe IN ('expense', 'income'))`

Two values. `transfer` was cut — see `DESIGN.md` §6. Stored as `TEXT` rather than an integer
because the string is self-describing when you are reading a `sqlite3` session, and a
`CHECK` list is the clearest possible statement of the domain rule. The Dart side is
`enum TransactionType`; the mapping happens in `Transaction.fromDb` / `toDb` and nowhere else.

`fromDb` maps an unrecognised value to a defined result rather than throwing. A row written by a
future version should not crash the current one — see `ARCHITECTURE.md` §5.

### `kategori_id INTEGER NULL ... ON DELETE SET NULL`

Nullable for two independent reasons, and both are load-bearing:

1. A transaction is allowed to have no category. The form offers a "no category" option, and
   forcing a choice would be a rule the product does not want.
2. Deleting a category must not delete transactions. The FK action is what guarantees this, and
   that guarantee belongs to the database rather than to a line of Dart in a repository.

`NULL` is a legal state with a defined rendering: grey icon, label "Tanpa Kategori"
(`DESIGN.md` §4, `TransactionListItem`). It is not "unknown" and not "broken".

The repository deletes the row and does nothing else. It does not null the column first — that
would be a second source of truth for a guarantee the schema already owns, and it would leave a
window where both are true and neither is.

### `kategori.tingkat_kebutuhan INTEGER CHECK (BETWEEN 1 AND 5)`

How essential the category is, from 1 (not needed) to 5 (essential). It is stored per category
rather than per transaction because the question is about the kind of spending, not one purchase:
"Transport" is essential whether the user took one bus or five. The default is 3 so a category
created before the SAW feature, or by a write path that does not set it, still has a usable value.

The SAW calculation reads it as **C4, a cost criterion** — a higher necessity lowers a
category's normalised value and therefore its savings priority. See `docs/features/saw/README.md`
for the method and `Q_SAW` (§5.10) for the read.

The version 5 migration adds the column with `DEFAULT 3` and then backfills the seeded names from
`seedCategories`, so an existing install keeps the questionnaire scores for Makanan through
Lainnya. A user's own category stays at 3 until they edit it in the category form.

### `dompet_id INTEGER NULL ... ON DELETE SET NULL`

Required by the form, and nullable in the schema. Those are not in conflict, because they are
enforced in two different places and each one is the right place for its own rule:

1. **The form requires it.** `TransactionFormScreen` shows a `Dompet` row for both types and
   refuses to save without a selection. A category belongs to an expense; a wallet belongs to
   every movement of money, because a rupiah that arrives has to land somewhere.
2. **The column stays nullable** because two stored states are legal without a wallet: a wallet
   delete, and any row written before the picker existed. `ON DELETE SET NULL` produces the first,
   history produces the second.

A `CHECK` would be the wrong tool for the first rule. It would reject a restore, an undo, and a
repository bug as a crash rather than as a field error, and it could not stop the real failure —
a row written with the wrong id, which is legal SQL and silent.

`ON DELETE SET NULL` is load-bearing as of the delete route. Deleting a wallet detaches its
transactions instead of taking them with it, and the money moves to the "Tanpa dompet" bucket
(§5.5) rather than disappearing from the balance.

### `tanggal` versus `created_at`

Two timestamps doing two different jobs, and conflating them is a real bug:

| | Meaning | Mutable | Drives |
|---|---|---|---|
| `tanggal` | When the transaction happened | Yes, by the user | Grouping, the period filter, the monthly summary, the report |
| `created_at` | When the row was written | Never | Audit, stable ordering within one day, restoring an undo in the right position |

Concretely: a user adds a coffee run on the 3rd for yesterday. `tanggal` is the 2nd, so it
appears under "Kemarin". `created_at` stays "now", so an undo puts it back at the position it
was just removed from, not somewhere else in the list.

Ordering uses `tanggal DESC, created_at DESC` so that two transactions with the same `tanggal`
have a stable, reproducible order instead of whatever SQLite returns.

**Both are `INTEGER` epoch milliseconds, and that is the whole point — never a date string.**
`tanggal` is a date-only field, so it stores local calendar midnight expressed as epoch
millis. It is still one absolute instant, and it is still a number, but pinning it to local
midnight rather than UTC midnight is what makes day grouping correct: a transaction written at
23:30 on the 2nd local time groups under the 2nd on any device, anywhere, in any timezone. The
app is single-user and single-device, so there is no reader that would disagree about which
instant this is.

The consequence is that `tanggal` must be compared against bounds computed the same way. The
period helpers in `lib/core/utils/date_format.dart` build their bounds from local `DateTime`
values, so the halves meet. Reading a `tanggal` back is always
`DateTime.fromMillisecondsSinceEpoch(...)`, never `DateTime.fromMillisecondsSinceEpoch(..., isUtc: true)` —
the latter silently shifts every transaction to the previous day in any timezone east of UTC.

Day arithmetic uses `DateTime(y, m, d - n)`, not `subtract(Duration(days: n))`. The latter steps
by a fixed 24 hours, which lands on the wrong calendar day across a daylight-saving boundary.
Indonesia has no DST, so this is belt-and-braces rather than a live bug here.

### `catatan TEXT NULL`

The only genuinely optional text field. `judul` is `NOT NULL` because every transaction needs a
label — a list row with no title is unreadable and untappable.

### `transaksi_item`: `nama`, `qty`, `harga`, `is_fee`

One row per line item the receipt scan read, as the user edited it before saving. `nama` is
`NOT NULL` with no `UNIQUE`: two rows may share a name and a row is identified by its id.
`qty` and `harga` are positive integers with schema-level `CHECK`s, the same trust boundary
`nominal` has — `harga` is the per-unit rupiah, never a computed line total, so the stored
values are independent facts rather than arithmetic that can disagree with itself. `is_fee`
marks a fee line the scan returned as one lump sum (its `Pajak`), which has no quantity to
edit: it is always `qty` 1, the form hides the quantity field, and the detail screen drops the
`×`. A fee is otherwise an item like any other — same columns, same trust boundary — so the row
sum still equals `nominal`.

The foreign key is `ON DELETE CASCADE`, unlike the two `SET NULL` keys on `transaksi`. A
category or wallet outlives any transaction that points at it; an item outlives nothing. There
is no "item without a transaction" state to render, so there is no null to leave behind. The
consequence is that undo must snapshot the items before the delete (§5.7): after the delete
there is nothing left to re-attach.

### `created_at`, and no `updated_at`

`created_at` is present because undo and audit need it. `updated_at` is **deliberately absent**:
v1 has no sync, no conflict resolution, and nothing that needs to know when a row last changed.
An unused column is a claim about the system's design that nothing backs up, and someone will
eventually read it and trust it. Add it when a second reader needs it.

### `saldo` on `dompet`, and why it is not the balance

`saldo` is a stored integer on the wallet row. It is **not** the source of truth for the balance
the user sees. The displayed balance is income minus expense summed from `transaksi` at read
time, per wallet (§5.5) and overall (§5.4).

**The column is written once and read nowhere.** `insert` leaves it at its `DEFAULT 0`, no code
updates it, and `Q_WALLET_BALANCES` computes the figure that is actually displayed. The one place
it was ever read — the wallet row, before `Wallet.saldo` became a joined value — showed `Rp 0`
next to a real balance.

It stays because dropping a column SQLite could not drop without a table rewrite would be a
migration for nothing, and because `NOT NULL DEFAULT 0` makes it free to keep. It is also a trap:
it is named like a balance, it sits on the same row as the name, and it is not one. Someone
adding an opening balance later will reach for this column first, and the correct thing is to
decide deliberately whether an opening balance belongs in the same arithmetic as a transaction —
`AGENTS.md` §6 says one computation, one place.

`dompet.nama` is deliberately not `UNIQUE`, unlike `kategori.nama`. Two people can both call a
wallet "Dompet Utama", and a wallet is identified by its id everywhere it is referenced. The
duplicate-name check the category form performs has no wallet equivalent because there is no
constraint to violate.

---

## 4. Index rationale

Five indexes, each traceable to a query. An index that cannot be traced to a query is a write
cost with no return.

| Index | Serves | Why this column |
|---|---|---|
| `idx_transaksi_tanggal (tanggal DESC)` | The base list query (§5.1) and the period filter | Every list load filters on a date range and orders by date. |
| `idx_transaksi_kategori (kategori_id)` | The category filter (US-7) and the `LEFT JOIN` to `kategori` for name, icon, and colour | The join and the filter are the same traversal, so one index serves both. |
| `idx_transaksi_dompet (dompet_id)` | The `LEFT JOIN` to `dompet` in `Q_WALLET_BALANCES` (§5.5) and the wallet name in `Q_LIST` | Same shape as the category index: the join key and the grouping key are the same column, so the index serves the traversal and the aggregation. |
| `idx_transaksi_tipe (tipe)` | The type filter (US-7) and the `CASE WHEN tipe` split in the summary and breakdown | Lowest cardinality of the four, but it is the one that cannot be derived from the date index. |
| `idx_item_transaksi (transaksi_id)` | `Q_ITEMS` (§5.9): the item list per transaction | The detail screen reads items by parent id; without the index that read scans the whole item table. |

`DESC` on the date index is not decoration. The default sort is newest first, so an ascending
index would let SQLite walk the range and then sort it. `DESC` lets the walk produce the final
order directly. The other three sort options fall back to a sort step, which is correct —
see the next two rows.

**No index on `nominal`.** Sorting by amount is a real feature. It does not get an index because
a compound `(tanggal, nominal)` only pays for itself when the sort is common *and* the table is
large, and this app's realistic ceiling is thousands of rows in a single device database. A
full scan of a few thousand rows is sub-millisecond. Adding the index now would be paying a
write cost on every insert for a dataset that does not exist. Recorded here so the omission is
a decision and not an oversight.

**No index on `dompet.nama`.** Nothing finds a wallet by name. `kategori.nama` does have one, from
its `UNIQUE` constraint, and the same traversal serves the uniqueness check.


---

## 5. Query catalogue

The queries the app actually runs. Named so the repositories can refer to them.

### 5.1 Base list — filter, sort, paginate

`Q_LIST`. Drives the Riwayat screen. Every `:param` is bound, never interpolated.

```sql
SELECT t.id, t.judul, t.nominal, t.tipe, t.kategori_id, t.dompet_id,
       t.tanggal, t.catatan, t.created_at,
       k.nama AS kategori_nama, k.icon_code, k.color_value,
       d.nama AS dompet_nama
FROM transaksi t
LEFT JOIN kategori k ON k.id = t.kategori_id
LEFT JOIN dompet   d ON d.id = t.dompet_id
WHERE (:kategori_id IS NULL OR t.kategori_id = :kategori_id)
  AND (:tipe        IS NULL OR t.tipe        = :tipe)
  AND (:from        IS NULL OR t.tanggal >=  :from)
  AND (:to          IS NULL OR t.tanggal <   :to)
ORDER BY t.tanggal DESC, t.created_at DESC
LIMIT :limit OFFSET :offset;
```

Three things are deliberate here.

**`LEFT JOIN`, not `INNER`.** A transaction with a null `kategori_id` must still appear. An
inner join would silently drop every uncategorised transaction, which is data loss in a query
that nobody would notice. The same applies to the `dompet` join, and for a longer reason: an
income row has no category by design, so every income in the database has a null `kategori_id`.
An inner join to `kategori` would delete all of them.

**Two joins, both on an indexed key.** `dompet_nama` exists because an income row has no category
to label itself with, and a list row that says "Tanpa Kategori" under every income is a rendering
of a state the form no longer allows. The expense rows keep the category as their label; they are
the ones with two parents to name.

**`:from` / `:to` as a half-open range.** `>= from AND < to`. This is what makes "Bulan Ini"
correct at the boundary: a range ending at `< 1 October 00:00` includes all of 30 September and
none of 1 October, with no special case for the last day of a month.

### 5.2 Monthly summary

`Q_SUMMARY`. Drives `MonthlySummaryCard`.

```sql
SELECT
  COALESCE(SUM(CASE WHEN tipe = 'expense' THEN nominal ELSE 0 END), 0) AS total_expense,
  COALESCE(SUM(CASE WHEN tipe = 'income'  THEN nominal ELSE 0 END), 0) AS total_income
FROM transaksi
WHERE tanggal >= :from AND tanggal < :to;
```

One conditional sum rather than two queries. The `COALESCE` is not optional: `SUM` over zero
rows returns `NULL`, not `0`, so an empty period would surface as a null where a zero is meant.

Net change is income minus expense, computed in Dart by `MonthlySummary` rather than selected
here. It is arithmetic over two values that already exist, not a third thing the database has to
go find.

### 5.3 Category breakdown

`Q_BREAKDOWN`. Drives the Laporan screen.

```sql
SELECT
  k.id                        AS kategori_id,
  coalesce(k.nama, 'Tanpa Kategori') AS nama,
  coalesce(k.icon_code, 0)    AS icon_code,
  coalesce(k.color_value, 0)  AS color_value,
  COALESCE(SUM(t.nominal), 0) AS total
FROM transaksi t
LEFT JOIN kategori k ON k.id = t.kategori_id
WHERE t.tipe = 'expense'
  AND t.tanggal >= :from
  AND t.tanggal <   :to
GROUP BY k.id
ORDER BY total DESC;
```

Grouping on `k.id` rather than `k.nama` so two same-named categories cannot be merged by
accident — the `UNIQUE` constraint makes that impossible today, but grouping on an id is the
rule that keeps it impossible if that ever changes.

The `coalesce` calls supply the rendering values for the null-category group, so a transaction
with no category still gets a row, an icon, and a colour instead of vanishing from the report.
That money is still someone's money.

Shares are computed in Dart as `total / grandTotal`. A period with no expense returns zero rows,
which is the empty state — there is no division by zero to guard against because there is
nothing to divide.

### 5.3b Income by wallet

`Q_INCOME_BY_WALLET`. The income half of the Laporan screen. Income carries no category (see
§5.1), so its only dimension is the wallet it landed in.

```sql
SELECT
  d.id                         AS dompet_id,
  coalesce(d.nama, 'Tanpa dompet') AS nama,
  COALESCE(SUM(t.nominal), 0)  AS total
FROM transaksi t
LEFT JOIN dompet d ON d.id = t.dompet_id
WHERE t.tipe = 'income'
  AND t.tanggal >= :from
  AND t.tanggal <   :to
GROUP BY d.id
ORDER BY total DESC;
```

The shape mirrors `Q_BREAKDOWN`: the `LEFT JOIN` plus the `coalesce` gives the null-wallet group
a row instead of dropping it, so income written before the picker existed, or left behind by a
wallet delete, still shows as "Tanpa dompet". Grouping on `d.id` rather than `d.nama` is the same
rule as the category query. Shares are again computed in Dart.

### 5.4 Balance

`Q_BALANCE`. The single place a balance is computed.

```sql
SELECT COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE -nominal END), 0) AS balance
FROM transaksi;
```

No date range. A balance is a balance — it is not a per-period figure. `MonthlySummary.net` in
§5.2 is the period-scoped version, and they are two different things that happen to be
arithmetic.

A negative result is a real state, not an error. The user is in debt and the app says so.

### 5.5 Per-wallet balances, and the money in no wallet

`Q_WALLET_BALANCES`. Drives the wallet rows on the Dompet screen. `Q_UNATTACHED` is the second
half of the same screen.

```sql
SELECT d.id, d.nama, d.created_at,
       COALESCE(SUM(CASE WHEN t.tipe = 'income' THEN t.nominal ELSE -t.nominal END), 0) AS saldo
FROM dompet d
LEFT JOIN transaksi t ON t.dompet_id = d.id
GROUP BY d.id
ORDER BY d.id;
```

```sql
SELECT COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE -nominal END), 0)
FROM transaksi
WHERE dompet_id IS NULL;
```

The `LEFT JOIN` is the whole point. An `INNER` join would drop every wallet the user has not
spent from yet, which is exactly the wallet a person opens this screen to create. A wallet with
no transactions is a real wallet holding `Rp 0`, and the row is the reason the screen exists.

The aliased column is `saldo`, the same name as the unused `dompet.saldo` column — it is
deliberately *not* `d.saldo`. `Wallet.fromDb` reads `saldo` and cannot tell the two apart, which
is the point: the model has one balance field and it holds the computed figure. Selecting `d.saldo`
as well would be a second value in the same row, and the repository would have to pick one.

Two queries, not one. The unattached group has no id to `GROUP BY` and cannot be a row in the
result above without a `UNION ALL` and a null-id branch that the Dart side then has to split
apart again. Two aggregates are clearer than one clever statement, and neither is a scan worth
optimising on a device database.

**Why the second query exists at all.** `Q_BALANCE` counts every row, and the wallet rows do not.
Two things produce a null `dompet_id`: a wallet delete, and any transaction the user entered
before the picker existed. Without this figure the Dompet screen would show rows that do not add up
to the balance printed directly above them, which is the exact defect the single-wallet list was
removed for. With it, the "Tanpa dompet" row is the rendering of that remainder and the column
sums to the card.

### 5.6 Transaction count for a category

`Q_COUNT_CATEGORY`. Powers the delete confirmation, per US-8. `Q_COUNT_WALLET` is the same
statement against `dompet_id` and powers the wallet delete confirmation.

```sql
SELECT COUNT(*) FROM transaksi WHERE kategori_id = :kategori_id;
```

One round trip, immediately before the dialog. It cannot be served from a cached count on the
list row, because the user may have been looking at a stale list for a while and the dialog
must not understate the number of records it is about to detach.

### 5.7 Soft delete and restore

`Q_DELETE` is a plain `DELETE FROM transaksi WHERE id = :id`. The transactions of a category
are not touched — `ON DELETE SET NULL` does that.

Restore re-inserts **with the original id**, plus every field:

```sql
INSERT INTO transaksi
  (id, judul, nominal, tipe, kategori_id, dompet_id, tanggal, catatan, created_at)
VALUES
  (:id, :judul, :nominal, :tipe, :kategori_id, :dompet_id, :tanggal, :catatan, :created_at);
```

This is why the schema uses `AUTOINCREMENT`. The snapshot carries the id, and re-inserting it
is what puts the row back where it was rather than at the end of the list. It is also why the
snapshot must be taken *before* the delete — after the delete, the id is gone and the category
reference is gone with it.

The snapshot carries the item rows too. `transaksi_item` is `ON DELETE CASCADE`, so the delete
above removes the items in the same statement and there is nothing left to re-attach. Restore
re-inserts the transaction first, then its items with the same `transaksi_id`, in one
`db.transaction(...)`:

```sql
INSERT INTO transaksi_item (transaksi_id, nama, qty, harga)
VALUES (:transaksi_id, :nama, :qty, :harga);
```

A restore that forgot the items would return a row whose detail screen claims an empty list —
a quieter data loss than a missing row, and harder to notice.

### 5.9 Item list per transaction

`Q_ITEMS`. Drives the item section on the detail screen and the editable rows on the form
after a scan:

```sql
SELECT id, transaksi_id, nama, qty, harga FROM transaksi_item
WHERE transaksi_id = :id
ORDER BY id ASC;
```

Ordered by `id ASC` so the list reads in the order the rows were written — the scan order,
then the user's edits. The item sum (`SUM(qty * harga)`) is computed in Dart at the UI edge,
not in SQL: it is displayed next to `nominal`, never stored, and never part of any
aggregation. Storing it would be a second source of truth beside `nominal` (§6).

### 5.10 Priority ranking

`Q_SAW` drives the Prioritas Hemat screen. It is one row per category with current-month expense,
and `Q_SAW_PREV` supplies the previous month's totals that C2 compares against.

```sql
SELECT
  k.id                            AS kategori_id,
  coalesce(k.nama, 'Tanpa Kategori') AS nama,
  coalesce(k.icon_code, 0)        AS icon_code,
  coalesce(k.color_value, 0)      AS color_value,
  coalesce(k.tingkat_kebutuhan, 3) AS necessity,
  SUM(t.nominal)                  AS total,
  COUNT(*)                        AS frekuensi
FROM transaksi t
LEFT JOIN kategori k ON k.id = t.kategori_id
WHERE t.tipe = 'expense'
  AND t.tanggal >= :from
  AND t.tanggal <  :to
GROUP BY k.id
ORDER BY total DESC;
```

```sql
SELECT t.kategori_id AS kategori_id, COALESCE(SUM(t.nominal), 0) AS total
FROM transaksi t
WHERE t.tipe = 'expense'
  AND t.tanggal >= :previous_from
  AND t.tanggal <  :from
GROUP BY t.kategori_id;
```

The `LEFT JOIN` and the `coalesce` calls are the same rule as `Q_BREAKDOWN`: uncategorised money
is still an alternative, labelled "Tanpa Kategori" with necessity 3. `COUNT(*)` is C3 and
`SUM` is C1's numerator; C1's denominator is the sum of the `total` column, computed in Dart.
The previous query is a separate statement because a category with no current expense is not an
alternative, so it must not appear in the ranking just because it was spent on last month.

`hasPreviousMonthData` is whether `Q_SAW_PREV` returned any row. When it is false, the repository
passes a null `previousExpense` to every alternative and C2 is zero; when it is true, a category
missing from the result grew from zero and its whole current expense is the increase. The two
cases are different and the null is what keeps them apart.

### 5.8 Wipe everything

`Q_WIPE`. Backs "Hapus Semua Data". Three deletes, one transaction, in FK-safe order:

```sql
DELETE FROM transaksi;
DELETE FROM kategori WHERE nama NOT IN (:seed_0, :seed_1, ... :seed_n);
DELETE FROM dompet;
```

`:seed_n` are the `seedCategories` names. The transactions go first so the `kategori` and
`dompet` deletes meet an already-empty child table, and `ON DELETE SET NULL` never fires — there is
nothing left to detach. Deleting `transaksi` cascades to `transaksi_item` in the same statement,
so the wipe needs no fourth delete and no new order: the items cannot outlive their parent by
construction. The seeded categories stay, matched by name rather than by id, so the
delete cannot drift from the list that seeded them. Nothing re-seeds afterwards.

---

## 6. Design decisions not visible in the DDL

**Balance is derived, never stored.** Covered in §3. Two sources of truth is how a number stops
matching the rows it is supposed to summarise.

**Soft detach is the schema's job, not the repository's.** Covered in §3. The repository issues
one `DELETE` and trusts the FK action.

**Aggregations run in SQL, not in Dart.** Every sum and group-by above is `SUM` / `GROUP BY`.
Pulling a few thousand rows into Dart to add them up is the difference between a list that
scrolls at 60 fps and one that does not, and the arithmetic is identical either way.

**Everything that writes goes through `db.transaction(...)`.** No single-statement write in this
app is important enough to skip it, and the moment version 2 arrives, skipping it is how a
migration ends up half-applied.

**One database handle, opened once.** `app_database.dart` holds a single `Database` for the
process lifetime. `sqflite` serialises access internally and a second handle is a second
connection with its own transaction scope.

**Seed data is applied once, inside `onCreate`.** The 11 categories and 1 wallet are always
inserted. The 90 sample transactions are optional demo data: they are inserted only when
`AppDatabase.includeDemoData` is true, which reads the build flag `CAQU_DEMO_DATA` and defaults to
off. The demo rows are dated relative to install time — the running month plus the two before it so
C2 has a real comparison and the report has a short history. Each month carries a Rp 5.000.000
salary and about Rp 4.3 million of expenses. The extra categories — Cicilan, Kebutuhan Keluarga,
and Tempat Tinggal — exist so the ranking has a spread of necessity values, a fixed monthly
obligation, and a rent-like essential cost. The seed runs in `onCreate` rather than in `onUpgrade`
so it happens exactly once, and a default install reaches the empty states directly. `PRD.md` §7
records both cases.

**Reset does not re-seed.** "Hapus Semua Data" empties `transaksi` and `dompet` and deletes every
category except the seeded ones, and nothing repopulates them afterwards. A reset that brought the
sample transactions back would make the button a lie. The seeded categories are matched by name
against `seedCategories`, not by id: an id range is only correct while the seed happens to land on
a fixed range, and a deleted seeded row leaves a hole. `AppDatabase.clearAllData` is the only caller and
runs all three deletes in one `db.transaction(...)`.

The receipt scan feature (`docs/features/receipt-scan/`) adds the table `transaksi_item` and its
index (v3), then the column `transaksi_item.is_fee` (v4) that marks a scanned fee line. The SAW
feature adds `kategori.tingkat_kebutuhan` (v5), the C4 input, and backfills the seeded categories.

---

## 7. Migration strategy

Schema version is 5. `onUpgrade` is a switch on the old version because the order the versions
were introduced has to stay readable: a v1 database runs steps 2, 3, 4, and 5 in order, and each
step is a `case` that falls into the next.

```dart
onUpgrade: (db, oldVersion, newVersion) async {
  switch (oldVersion) {
    case 1:
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transaksi_dompet ON transaksi(dompet_id)',
      );
      continue v2;
    v2:
    case 2:
      await db.execute(createTransaksiItemTableV3);
      await db.execute('CREATE INDEX idx_item_transaksi ON transaksi_item(transaksi_id)');
      continue v3;
    v3:
    case 3:
      await db.execute('ALTER TABLE transaksi_item ADD COLUMN is_fee INTEGER NOT NULL DEFAULT 0');
      continue v4;
    v4:
    case 4:
      await _addKategoriNecessity(db);
      break;
  }
}
```

**The index creation is `IF NOT EXISTS`, and that is not a stylistic choice.** The index and the
version bump did not ship in the same build. An install that ran the build where `createIndexes`
already listed `idx_transaksi_dompet` while `schemaVersion` was still 1 holds a database with
`PRAGMA user_version = 1` and all four indexes already present. A plain `CREATE INDEX` on that
database raises `index idx_transaksi_dompet already exists`, `openDatabase` fails, and the app
cannot start — which is what happened, on a real device, before the `IF NOT EXISTS`. `IF NOT EXISTS`
is idempotent, so the migration is safe for both the database that has the index and the one that
does not, and it costs nothing on a clean upgrade.

**Version 2 is one index and nothing else.** `idx_transaksi_dompet` is additive: it adds no
column, moves no row, and cannot lose data, so it needs no user consent. `dompet_id` went from
"referenced, never traversed" to the join key of `Q_WALLET_BALANCES` and the wallet name in
`Q_LIST`, and an existing install of any size runs both against an unindexed foreign key.

No data migration accompanies it. Every row already holds a valid `dompet_id` or `NULL`, and both
are legal stored states (§3), so there is nothing to backfill. The rows that read `NULL` are
correct as they are and are shown to the user as the "Tanpa dompet" bucket rather than being
silently reassigned to a wallet the user never chose.

**Version 3 is one table and its index.** `transaksi_item` plus `idx_item_transaksi` are
additive: no existing table is touched, no row moves, and an install that never scans holds an
empty child table, which is a legal state — the detail screen renders "no items" rather than an
error. A v1 database upgrades straight to 3, so it must run *both* steps: `case 1` flows into
`case 2` with a labelled `continue`, not a `break`. A `break` after `case 1` would leave a v1
database without the item table while reporting version 3. This is the second case the
switch shape was written for.

**Version 4 is one column: `transaksi_item.is_fee`.** The receipt scan returns a tax as one lump
sum with no quantity, and the user edits it beside the goods rows. `is_fee` marks that line so the
form hides the quantity field and the detail screen drops the `×`; every other row is a good and
keeps both. It is additive and safe: `ALTER TABLE ... ADD COLUMN is_fee INTEGER NOT NULL DEFAULT 0`
adds no table, moves no row, and backfills every existing item as a good, which is what they are.
The same `continue` chain runs all earlier steps for a v1 database, so `case 2` now flows
into `v3` rather than breaking, and `case 2` builds the table in its version 3 shape (`createTransaksiItemTableV3`,
no `is_fee`) so that `case 3` can add the column without a duplicate.

**Version 5 is one column: `kategori.tingkat_kebutuhan`.** It is the C4 input for SAW, an integer
1–5 with a `CHECK`, `NOT NULL DEFAULT 3`. The `ALTER` is additive and safe: it adds no table,
moves no row, and every existing category becomes level 3. The migration then backfills the eleven
seeded names from `seedCategories`, so an install that already scored "Makanan" as essential keeps
that meaning instead of silently resetting it to the default. Categories the user created keep
level 3 until edited; there is no honest way to infer their score from the data on the device.

The backfill is a name match, not an id range, for the same reason the reset is: ids are only
stable while the seed happens to land on them, and a deleted seeded row leaves a gap. The
migration also checks `PRAGMA table_info(kategori)` before the `ALTER` because a hand-built v4
test database may already carry the column, and a plain `ALTER` would abort the open. A real v4
database never does. The check costs one pragma and makes the migration idempotent, which is the
same trade `_indexDompet` makes with `IF NOT EXISTS`.

### The three kinds of change

**Additive — safe, no consent needed.** A new table, a new nullable column, a new index.

```sql
ALTER TABLE transaksi ADD COLUMN catatan TEXT NULL;
ALTER TABLE transaksi ADD COLUMN ref TEXT NULL;
CREATE INDEX idx_transaksi_catatan ON transaksi(catatan);
```

SQLite's `ALTER TABLE` supports `ADD COLUMN` and `RENAME` only. It cannot drop a column or
change a type, which shapes everything below.

**Semantics change — never done in place.** If a column's meaning has to change, add a new
column, backfill it, switch the reads, and drop the old one in a *later* version. SQLite cannot
alter a type, and a `RENAME` that carries rows with a different meaning produces a table that
looks fine and reads wrong.

**Destructive — requires explicit user consent.** Dropping a column that holds data the user
entered. This is why "Hapus Semua Data" exists as a user-facing action in `docs/tasks/T23.md`
rather than as a silent migration step: the app must never discard a user's records to make a
schema change convenient.

### Known constraints to be aware of

`kategori.nama` is `COLLATE NOCASE UNIQUE`, so renaming a category to a name that differs only in
case is rejected by the database — "Makanan" and "makanan" cannot both exist. The form checks for
this first (US-8) so the user gets "Kategori sudah ada" as a field error rather than a constraint
violation as a crash. Dropping the collation to allow such a pair is a migration with real
consequences and should not be done casually.

`AUTOINCREMENT` is what makes the undo restore work (§5.7). Removing it in a future migration
would break undo unless the snapshot also captured a monotonic timestamp to sort by instead.

### A note on `nominal` and the future

If the app ever needs a currency other than rupiah, `nominal INTEGER` becomes wrong in a way
that no migration fixes cleanly, because "1.000" is ambiguous between one thousand and one
point zero. The right move at that point is an integer amount plus an explicit `mata_uang`
column, introduced as an additive change. Worth knowing now, before the first row that makes it
painful.
