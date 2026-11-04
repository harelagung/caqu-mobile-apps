# PRD — Caqu (Catatan Saku)

Version 1.0 · 2026-09-27 · Status: agreed, ready for build

## 1. Summary

Caqu is an offline Android expense tracker. A person records what they spend and earn,
groups it into colour-coded categories, and reviews it per month. Everything is stored on the
device in SQLite. There is no account and no server; the optional receipt scan is the only
network call, and it is absent from builds without an API URL.

The report also answers the forward-looking question: which categories are the best candidates
for saving next month. A SAW (Simple Additive Weighting) ranking scores each category on its share
of spending, its increase over the previous month, how often it was used, and how essential it is.

The app lock is optional. On first launch the app opens straight in; the user can turn on a
4-digit PIN from Profile, and once it is on the app re-locks whenever it leaves the foreground.

## 2. Problem

Keeping a cash record in a notebook works until you want to know where the month went. The
common existing options fail in one of two ways: a notebook gives no totals, and a bank app
only shows what a particular bank already knows about. Caqu covers the gap for someone who
wants three things at once: fast capture, a plain answer per category, and no bank connection.

## 3. Goals and non-goals

### Goals for v1
1. Record an income or expense in under five seconds.
2. See total income, total expense, and balance for any month at a glance.
3. Find a specific past transaction by keyword, category, or date range.
4. Organise records into categories that are visually distinct without reading a legend.
5. Offer an app lock the user can turn on, so the record can be kept private on a shared phone.
   Not a default: the lock is opt-in, and a user who never turns it on has no lock at all.
6. Work with no network connection, indefinitely.
7. Rank categories by how much sense it makes to cut them, using SAW over the month's expenses,
   so the report produces a recommendation rather than only a history.

### Non-goals for v1
Bank sync, shared/multi-user budgets, receipt photos, recurring transaction rules, export to
CSV or PDF, push reminders, a charting library, cloud backup, and any form of account system. See
`AGENTS.md` §9 for the full cut list.

## 4. Persona

**Rina, 22, student in Bandung.** Records roughly 30 transactions a month, mostly food and
transport, occasionally a part-time payment. Checks her spending on the last three days of the
month. Uses a mid-range Android phone on an intermittent connection, so an app that stalls
without signal is a dealbreaker. Will not make an account anywhere.

## 5. User stories and acceptance criteria

### US-1 Turning the app lock on
As a user, I decide whether this app needs a PIN at all, and set one if it does.

- Given the app has never been opened, when I launch it, then I go straight to Home. No PIN is asked for.
- Given I turn "Kunci Aplikasi" on in Profile, then the "Buat PIN" screen opens and I set a 4-digit PIN and its confirmation.
- Given the two entries differ, when I confirm, then I see "PIN tidak cocok" and stay on the screen.
- Given fewer or more than 4 digits entered, when I confirm, then the confirm button is disabled.
- Given the PIN is stored, then I am returned to Profile, the switch is on, and "Ganti PIN" appears beside it.
- Given the lock is on, then "Ganti PIN" is offered; given it is off, the row does not exist rather than existing disabled.
- Given I turn the lock off, then a confirmation names the consequence before anything is deleted from the store.

### US-2 Unlock and auto-lock
As a user, I unlock quickly and the app re-locks by itself when I put the phone down.

- Given no PIN is configured, when I launch the app, then I land on Home and no lock screen is ever shown.
- Given the app is locked, when I enter the correct PIN, then I land on Home.
- Given I enter a wrong PIN, then the dots shake, I see "PIN salah", and the field clears.
- Given the app was in the foreground, when it goes to background, then it is locked the next time it returns to the foreground.
- Given the app is locked, then no transaction data is visible on screen. The tree underneath still holds it, so this is a statement about what the user can see, not about what is mounted.

### US-3 Create a transaction
As a user, I add an expense or income with the fewest possible taps.

- From Home, tapping the "Pengeluaran" tile opens the form with type preset to expense; "Pemasukan" presets to income.
- From Riwayat, a FAB opens the form with no preset.
- The amount field accepts digits only and the keyboard is numeric.
- Given amount is empty or zero, when I save, then I see "Nominal harus lebih dari 0" and nothing is written.
- Given the title is empty, when I save, then I see "Judul wajib diisi".
- Given the date is in the future, when I save, then I see "Tanggal tidak bisa di masa depan".
- Given the form is valid, when I save, then the transaction is written, the form closes, and the list shows it immediately.
- Given I set a date other than today, then the list groups it under that date's heading.

### US-4 Edit a transaction
As a user, I correct a mistake without deleting and re-entering the record.

- Tapping a row in Riwayat opens a read-only detail screen.
- Tapping "Edit" on the detail screen opens the form pre-filled with every field.
- Saving persists the changes and the detail screen reflects them on return.
- Given I change only the category, then amount, title, and date are unchanged.

### US-5 Delete a transaction
As a user, I remove a record I regret adding, and I can change my mind instantly.

- Swiping a row in Riwayat left or right reveals a delete affordance.
- After confirming the swipe, the row disappears and a snackbar offers "Undo".
- Given I tap Undo within the snackbar's lifetime, then the transaction returns at its original position and with all fields intact.
- Given the snackbar times out, then the deletion is permanent.
- Given I delete from the detail screen, then a confirmation dialog appears first; confirming deletes and returns to Riwayat.
- Deleting never affects any other transaction.

### US-6 Monthly summary
As a user, I see where this month stands without doing arithmetic.

- Riwayat opens with the period set to "Bulan Ini".
- The summary card shows total expense, total income, and the net change for that period.
- Given the period has no transactions, the card shows Rp 0 for all three figures and a "Belum ada transaksi" line.
- Changing the period updates the summary card and the list in the same frame.

### US-7 Filter, sort
As a user, I find a transaction among many by narrowing rather than by typing.

- The filter sheet can narrow by category, by type, and by period simultaneously.
- Given filters are active, then a removable chip row shows each one with a clear control.
- The sort sheet offers newest first, oldest first, largest amount, and smallest amount.
- Filters and sort compose: a category plus a type returns the intersection.
- Given a filter returns nothing, then an empty state names the active filters rather than saying "no data".
- **Cut from v1: the search field.** It had exactly one entry point — the bar on Home — and
  removing that bar removed the feature. PRD §10 records the cut. The story above is only partly
  served without it: there is no way to reach a row by its text.

### US-8 Manage categories
As a user, I create categories that match how I actually spend, and I can retire ones I no longer use.

- The category list shows each category with its icon, colour, and the number of transactions using it.
- Given I save a category with an empty name, then I see "Nama kategori wajib diisi".
- Given I save with a name already in use, then I see "Kategori sudah ada".
- The form offers exactly eight colour swatches and forty curated icons; no free colour picker.
- Given I delete a category that has transactions, then a dialog states how many are affected; confirming deletes the category and those transactions show as "Tanpa Kategori".
- Given I delete a category with no transactions, then a confirmation dialog is enough.

### US-9 Wallets and balance
As a user, I split my money into the pockets it actually lives in, and I see a running balance.

- Dompet shows the balance as income minus expense for the whole record, and one row per wallet
  with that wallet's own balance. The rows add up to the figure above them.
- I can add a wallet with a name of my choosing, rename it, and delete it.
- Given no wallet exists, the screen says "Belum ada dompet" and offers to create one; the same
  dialog is reachable from the transaction form, so an empty wallet list is never a dead end.
- Given I delete a wallet that has transactions, then a dialog states how many are affected;
  confirming deletes the wallet and those transactions show as "Tanpa dompet". The money stays in
  the balance.
- Given a wallet is empty of transactions, it still appears, reading Rp 0. That is the wallet the
  user just created.
- Editing a wallet's balance directly is not offered, and there is no opening balance. Balance is
  derived from transactions; see `DATABASE.md` §3.
- **Cut: filtering the Riwayat list by wallet.** The picker writes a `dompet_id` on every row, so
  the filter is a data change rather than a redesign, but nothing else in v1 needs it and the
  period filter already covers the "show me less" case.

### US-9a A transaction belongs to one wallet, and an expense to one category
As a user, I say where the money went and which pocket it came from.

- The form has a `Dompet` row for both types, and neither saves without a choice.
- A category says what the money was for, so the `Kategori` row is an expense's alone. Income has
  no category, and an income row written from the form carries no `kategori_id`.
- An expense's `Kategori` row is also required. "Tanpa Kategori" is no longer offered, though it
  remains the rendering of a category that was later deleted, and of rows written before the rule.
- The picker shows the wallet name and nothing else: the balance belongs to the Dompet screen.
- In the Riwayat list an expense is labelled with its category and an income with its wallet,
  because an income has no category to be labelled with.

### US-10 Report by category and by wallet
As a user, I see which category dominated my spending, and where my income came from, for a period I choose.

- A direction control switches the report between Pengeluaran and Pemasukan.
- Pengeluaran shows the period's total expense, a donut ring of the category shares, and a ranked list of categories, largest first. Each row shows the category name, the amount, and its share of the total as a percentage.
- Pemasukan shows the period's total income and a ranked list of wallets, largest first, because income carries no category. The ring and bars use one peach hue stepped by rank, since a wallet has no stored colour.
- Given the period has no expense (or no income), the screen shows an empty state.
- A period control offers Bulan Ini, Bulan Lalu, Semua, and a custom range the user picks from a date picker. Picking a range writes the one shared filter, so Home and Riwayat describe the same period.
- No chart library is used; the ring is `CustomPaint` and the bars are layout, not plotting.

### US-11 Settings
As a user, I manage my identity in the app and reset it when needed.

- The profile screen greets me by the name I set and shows my chosen avatar colour.
- Given I clear the name and save, then the greeting falls back to "Halo" without a name.
- "Ganti PIN" requires the current PIN before accepting a new one, and only exists while the lock is on.
- "Hapus Semua Data" asks for confirmation, states exactly what is deleted, and does not restore the demo sample data afterwards. It asks for the PIN only while the lock is on; with the lock off it says why there is no PIN rather than showing a field that would reject everything.
- The app version is displayed from the package metadata, not hard-coded.

### US-12 Scan a receipt
As a user, I photograph a shopping receipt so the expense form is prefilled and I only review and save.

- Given I open "Tambah Transaksi" in expense mode, then a "Scan Struk" action is offered; the scan never saves anything on its own and I always tap "Simpan".
- Given the build has no API URL or the device reports no connection, then the action is disabled with the hint "Butuh koneksi internet" and the rest of the form still works by hand.
- Given it is the first scan, then a consent dialog titled "Kirim foto struk?" explains the photo is sent to an AI service and not stored by Caqu, with actions "Batal" / "Lanjutkan"; nothing leaves the device before "Lanjutkan".
- Given consent was accepted once, then the next scan skips the dialog; given I tap "Batal", then nothing is stored and nothing starts.
- Given I continue, then a source sheet offers exactly "Ambil Foto" and "Pilih dari Galeri" for one photo, with progress text "Membaca struk..." while the photo is processed.
- Given I cancel the picker, then the flow ends silently with no message and no network call.
- Given the photo is not JPEG, PNG, or WebP, then the app stops before upload with the unsupported-format message and makes no network call.
- Given the scan returns merchant, date, total, and a category suggestion, then judul is set from merchant only if empty, nominal from total only if empty, kategori from the suggestion only if none is chosen, tanggal is set when the scan returned a valid date, dompet is never set, and tipe is unchanged.
- Given all fields were read, then I see "Periksa hasil scan sebelum menyimpan."; given some fields are null, then I see "Sebagian data tidak terbaca. Lengkapi sendiri.".
- Given any failure, then the form stays usable by hand and shows the matching message for offline, timeout, not-a-receipt, rate limit, too large, unsupported format, or generic failure; no message contains a status code, a URL, a token, or a stack trace.
- Given I tap "Simpan" after a scan, then a normal transaction row is written through the existing save path.

### US-13 Prioritise which spending to cut
As a user, I see which categories are the best candidates for saving, with the arithmetic visible
instead of a black-box score.

- Laporan offers "Prioritas Hemat" in both directions; tapping it opens the ranking for the current
  month, and the month control can step back to earlier months but not forward past the current one.
- The ranking lists only categories with an expense in the selected month, highest SAW score first.
  A category spent on only in the previous month is not an alternative.
- Each row shows its rank, category name, and score; the screen also shows the four weights, the
  month's total expense, and a per-criterion table with the raw value and the normalised value.
- The four criteria are fixed from the questionnaire: share of expense (C1, benefit), increase over
  the previous month (C2, benefit), transaction frequency (C3, benefit), and necessity (C4, cost).
  The weights are 0.2651, 0.2465, 0.2419, and 0.2465.
- Necessity is a property of the category, set 1–5 in the category form, not a property of one
  transaction. A category without an explicit value reads 3.
- Given the selected month has no expense, the screen shows an empty state and no ranking.
- Given the previous month has no expense at all, C2 is zero for every category rather than making
  the score undefined. A category that grew from zero in a month that does have data receives its
  full current expense as the increase.
- Uncategorised spending appears as "Tanpa Kategori" with necessity 3 rather than disappearing.

## 6. Data model

Three tables: `kategori`, `dompet`, `transaksi`. A transaction belongs to at most one category
and at most one wallet; a category and a wallet each have many transactions. The form requires
both — the category for an expense only — while the columns stay nullable, because a deleted
parent and a row written before the rule are both legal stored states.

**The DDL, the ERD, the per-column rationale, the index rationale, the query catalogue, and the
migration strategy are in [`DATABASE.md`](DATABASE.md).** That file is the source of truth for
the schema; this section states only what a product reader needs.

What matters here:

- A transaction is either an expense or an income. Nothing else — `transfer` was cut.
- An expense carries a category, and the form requires one. An income has none, so an income row
  written from the form stores a null there. A stored null on an expense means its category was
  deleted, or the row predates the rule: either way it reads "Tanpa Kategori".
- A category stores a necessity level from 1 to 5, with 5 the most essential. It is the C4 input
  for the SAW ranking and is edited on the category form; existing categories default to 3.
- A transaction carries a wallet, and the form requires one. A stored null means the wallet was
  deleted, or the row predates the picker; those transactions read "Tanpa dompet" and their money
  stays in the balance.
- Amounts are whole rupiah. Timestamps are epoch milliseconds in UTC. Neither is stored
  pre-formatted.
- `tanggal` (when it happened, user-editable) and `created_at` (when the row was written, not
  editable) are separate fields doing separate jobs.
- Balance is derived from the transactions, never stored as a number that could disagree with
  the list it summarises.

Settings that are not relational live in `shared_preferences`: `pin_hash`, `pin_salt`,
`user_name`, `avatar_color`, `theme_choice_v1`, and the scan's `scan_device_token` and
`scan_consent_v1`.

## 7. Seed data

Applied once when the database is created:

- 11 categories: Makanan, Belanja, Transport, Hiburan, Tagihan, Cicilan, Kebutuhan Keluarga,
  Tempat Tinggal, Kesehatan, Pendidikan, Lainnya
- 1 wallet: "Dompet Utama"
- 0 transactions by default.

A demo build (`--dart-define=CAQU_DEMO_DATA=true`) adds 90 sample transactions across the current
and two previous months so the summary card, the report, and the SAW ranking have something to
show. Each month has a Rp 5.000.000 salary and about Rp 4.3 million of expenses, leaving a realistic
surplus. The previous months give C2 a real comparison, and the extra categories (Cicilan,
Kebutuhan Keluarga, Tempat Tinggal) add a fixed monthly obligation, a high-necessity category, and
rent to the ranking. Salary rows carry no category, because the form does not offer one.

Consequence: a clean install now reaches the empty states directly, so they are covered by widget
tests on the default test database rather than by manual inspection. "Hapus Semua Data" still
empties `transaksi` and `dompet`, so the Riwayat, the Dompet list, and the form's wallet row go
empty in a single action.

## 8. Visual design summary

Full specification in `DESIGN.md`. In brief: a *Split Canvas* pattern. Home is a solid warm
peach canvas; Riwayat, Dompet, Report, and Profile put a peach header above a single large
dark rounded sheet that holds all content. Forms and the PIN screens are neither. No screen
mixes the two modes.

Three colour values deviate from the obvious choice because the obvious choice failed WCAG AA:
`navInactiveOnPeach`, `expenseOnPeach`, and `incomeOnPeach`. Do not normalise them back to the
more saturated variants.

## 9. Non-functional requirements

| Requirement | Target |
|---|---|
| Cold start to unlock screen | under 1.5 s on a mid-range device |
| Save a transaction | under 100 ms to list refresh, excluding the form itself |
| List with 1000 transactions | scrolls at 60 fps; grouping is computed per build, not per row |
| Text contrast | WCAG AA: 4.5:1 body, 3:1 large text and UI icons |
| Touch targets | 48 dp minimum for anything tappable |
| Offline | no network permission required at runtime |
| Failure behaviour | a failed write shows a snackbar and leaves the form populated; it never silently drops data |

## 10. Risks

| Risk | Mitigation |
|---|---|
| Category soft-detach surprises the user about lost history | The confirmation dialog states the exact transaction count affected before they commit. |
| The lock is off by default, so anyone holding the phone can read the records | **Accepted trade-off, not mitigated.** The switch in Profile and the confirmation before turning it off both say so in words. A default-on lock was considered and rejected: it put a wall in front of a user who did not ask for one. |
| With the lock off, "Hapus Semua Data" has no PIN guard | **Accepted trade-off, not mitigated.** A mis-tap is the only thing the PIN was separating there. Refusing the wipe until the lock came back was considered and rejected, because it would make a user's own data undeletable. |
| A user who turns the lock off and then forgets the PIN never set one they forgot | Nothing to recover, by construction: turning it off deletes the hash and the salt. |
| Seeded sample data mistaken for real records | **Mitigated by default.** A fresh install no longer seeds transactions; samples exist only in installs older than T35 and in builds made with `--dart-define=CAQU_DEMO_DATA=true`. Those two cases still have no in-app marker, so the residual risk is limited to them. |
| PIN typed wrong with no recovery | Out of scope for v1; documented in `LAPORAN.md` as a known limitation. Adding a recovery question is the v2 fix. |
| Two sibling Flutter projects broke from the SDK upgrade | Recorded in `AGENTS.md` §10; not this repo's concern. |

## 11. Definition of done for v1

- [ ] All user stories satisfy their acceptance criteria
- [ ] `flutter analyze` reports zero issues
- [ ] `flutter test` is green
- [ ] `flutter build apk --debug` produces an installable APK
- [ ] Every screen's loading, empty, error, and populated state has been seen on a device
- [ ] `LAPORAN.md` is complete
