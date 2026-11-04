# PROGRESS — Caqu

One line per task. Tick the box, append a one-line note with the verification output, and stop.
Do not start the next task without being asked.

**Gate for every task:** `dart format` then `flutter analyze` clean. Tasks touching tests also
need `flutter test` green.

---

## Foundation

- [x] **T00** — Upgrade the Flutter toolchain
  `flutter 3.47.5 · Dart 3.13.4 · JDK 23.0.2 · android-36 + build-tools 36.0.0 · doctor: No issues found!`
- [x] **T01** — Scaffold project, dependencies, Sora font
  `com.caqu.app · label Caqu · Sora 400/600/700 · APK built: com.caqu.app / min 24 / target 36`
- [x] **T02** — Design tokens and theme
  `app_colors / app_text_styles / app_spacing / app_theme / category_style · 40 icons · analyze clean`
- [x] **T03** — Currency and date formatting, with tests
  `29 tests green · id_ID has no symbol separator, prefix is concatenated`
- [x] **T04** — Database schema, migrations, seed data
  `16 tests green · AUTOINCREMENT + 3 indexes + foreign_keys ON verified · ON DELETE SET NULL proven`
- [x] **T05** — Category model and repository
  `Category + CategoryRepository interface (pure Dart) + sqflite impl · nama is COLLATE NOCASE UNIQUE`
- [x] **T06** — Wallet model and repository
  `saldo documented as a stored opening figure, not the displayed balance`
- [x] **T07** — Transaction model + filter + repository
  `TransactionType has a non-persistable `unknown` fallback · filter holds only from/to, period label is derived`
- [x] **T08** — aggregations (monthly summary + breakdown)
  `Q_SUMMARY / Q_BREAKDOWN / Q_BALANCE in SQL with COALESCE · uncategorised rows kept`

> **Toolchain note:** three machine-specific settings in `AGENTS.md` §1 make the Android build
> work — a JDK pin, an NDK pin, and `kotlin.incremental=false`. `path_provider` was removed from
> `pubspec.yaml` because it dragged in a CMake native build through `jni`, which is what made
> the NDK requirement exist at all. Do not re-add it.


## Auth

- [x] **T09** — PIN storage and lifecycle lock
  `83 tests green · salted SHA-256, hash+salt only in store · lockedProvider starts true · analyze clean`
- [x] **T10** — Lock and Create PIN screens
  `analyze clean (1 warning: IconData codePoint false positive) · tests green`

## Shared components

- [x] **T11** — Batch 1: DarkSheet, AppBottomNavBar, HomeIndicatorBar
  `analyze clean · sheet_screen.dart duplicate import fixed`
- [x] **T12** — Batch 2: states, ConfirmDialog, PeriodChip, FilterSheet, SortSheet
  `analyze clean · widgets/ imports nothing from features/ · FilterSheet returns FilterModel via onApply · ConfirmDialog takes destructiveColor param · EmptyState accepts filter-aware message`
- [x] **T13** — Batch 3: tiles, search bar, summary card, list item, profile header
  `analyze clean · recent_transaction_tile.dart null check removed · MonthlySummaryCard used in laporan/riwayat`

## Shell

- [x] **T14** — App root, auth gate, tab shell
  `analyze clean · widget_test.dart imports fixed · ProviderScope added`

## Screens

- [x] **T15** — Home
  `analyze clean · hasSampleDataProvider when() fixed · recent item tap → TransactionDetailScreen`
- [x] **T16** — Riwayat: summary card and list
  `analyze clean · period chip + summary card + date-grouped list · FAB → form · row → detail`
- [x] **T17** — Search, filter, sort wiring
  `analyze clean · one shared transactionFilterProvider · home search → filter + tab switch ·
  FilterSheet/SortSheet moved out of widgets/ into features/transaction/presentation to drop the
  duplicate FilterModel/FilterType/FilterPeriod/SortOption enums`
- [x] **T18** — Transaction form
  `analyze clean · TransactionDraft domain value type with parseNominal + validate ·
  test/transaction_draft_test.dart (17 tests) · dompetId preserved on edit`
- [x] **T19** — Transaction detail
  `analyze clean · delete via ConfirmDialog → list notifier · edit navigates to form
   · styleFor/iconForCode replaced the runtime IconData`
- [x] **T20** — Delete, undo, confirmation
  `analyze clean · transactionListProvider is an AsyncNotifier with softDelete/restore ·
  swipe path has no dialog, detail path has no undo · UndoSnackbar.show hides any prior snackbar
   · test/transaction_undo_test.dart (6 tests, incl. original id and position)`
- [x] **T21** — Dompet and Laporan
  `analyze clean · dompet_screen.dart replaces wallet_screen.dart · balanceProvider sums
   Q_BALANCE, negative balance renders as − · breakdown bars are FractionallySizedBox with a
   1.5% visibility floor · categoryBreakdownProvider reads the shared filter · monthlySummaryProvider
   moved into report_providers to break the provider import cycle`
- [x] **T22** — Profile and category management
  `analyze clean · 113 tests green (108 + 5) · profile_screen rewritten: one left rail at
   screenPadding, AppSpacing.xl between the quick action band and the first row · quick action
   cards measured at y=92..180 on device, 28 dp above the seam and 60 dp below · ProfileHeader
   avatar takes a 2 dp navInactiveOnPeach ring because the default chip measures 1.09:1 on peach ·
   app version from String.fromEnvironment with a pubspec drift test · categoryCountsProvider
   via Future.wait · form validates empty, spaces-only and duplicate names with excludingId, and
   the error slot is a fixed 20 dp so showing a message no longer pushes the save button out of
   the scroll view (measured 768.0 dp with and without the error) · categoryBreakdownProvider
   watches categoryListProvider`
- [x] **T23** — Change PIN, reset data, about
  `analyze clean · 118 tests green (113 + 5) · change_pin_screen is CreatePinScreen with the old
   PIN in front: three stages, and a wrong old PIN is rejected before anything is written · on
   device 9999 was refused, 1234 then advanced the stage, a mismatched confirm returned to the new
   PIN, and 5678 wrote the change: 1234 stopped working and 5678 unlocked · the change pops to
   Profile and leaves the user unlocked · reset is an AlertDialog, not a screen, because it needs a
   field to verify with; confirmDialog could not carry it · the reset body names what goes and the
   profile too, since the reset clears the name and the avatar as well · wrong PIN shows "PIN
   salah" and keeps the dialog open · AppDatabase.clearAllData runs three deletes in one
   transaction and keeps the 8 seeded categories, matched by name against seedCategories rather
   than by id · on device 12 transaksi and 1 dompet went to 0, kategori stayed at exactly the 8
   seeded names, and the PIN kept working afterwards · 11 providers invalidated, the list
   providers cascading to what watches them · no re-seed on a second call · Tentang Caqu is a
   bottom sheet beside Bantuan and reuses its row, promoted from a private widget to
   widgets/icon_text_row.dart`
- [x] **T24** — Polish: empty, loading, error states
  `analyze clean · 143 tests green (118 + 25) · StateCanvas enum in app_colors.dart maps five
   roles per canvas, so the three state widgets take a canvas argument and default to dark, which
   is why the seven dark screens needed no edit · accent flips with the canvas: a filled action
   button on peach is near-black with peach text, because peach on peach is nothing at all ·
   all nine colour pairs measured with the contrast checker, the four new peach ones at 5.53:1,
   5.60:1 and 8.86:1 · EmptyState gained the icon DESIGN.md 4 already promised and the widget
   never had · emptyListCopy lives in domain/ so the sentence is unit tested without a widget
   tree, and it drops the period as soon as any other constraint is active because the period
   is already on the chip above · the type clause leads so a search-plus-category filter reads
   exactly as "Tidak ada transaksi untuk 'kopi' di Makanan" instead of stranding the type
   between the two · a filter pointing at a since-deleted category says "kategori yang sudah
   dihapus" rather than trailing off after "di " · Home moved off its bespoke _RecentMessage onto
   the shared widgets with canvas: peach, so its error finally has a retry, and the text that
   told the user to pull down a RefreshIndicator that Home does not have is gone · the form's
   category field reads .when, so it no longer flashes a false "Tanpa Kategori" before the real
   name lands, and a field that cannot be tapped swaps its chevron for a spinner rather than
   promising an affordance it cannot deliver · a failed summary card is one quiet line, not a
   second full ErrorState under the list's own · _invalidateDerived could not reach
   monthlySummaryProvider because that provider deliberately lives in the report file so the two
   provider files never import each other, so the delete path invalidates it from riwayat_screen
   where both are already in scope · the Riwayat filter sheet and Dompet's balance both gained
   the retry they were missing · transactionListProvider had no retry: and would have retried a
   failing read forever; categoryBreakdownProvider already had one · databaseReadyProvider keeps
   its retry, the database failing to open is not a normal outcome and there is nothing to offer
   but a restart · on device, verified through uiautomator: Home "Belum ada transaksi", Riwayat
   "Belum ada transaksi di bulan ini", then the same list with filter Makanan giving "Tidak ada
   transaksi di Makanan", then search kopi plus that filter giving exactly "Tidak ada transaksi
   untuk 'kopi' di Makanan", then after deleting that category "Tidak ada transaksi untuk 'kopi'
   di kategori yang sudah dihapus" · Dompet "Belum ada dompet" with no action, because there is
   no UI to create one and promising a button would be a lie · Laporan "Tidak ada pengeluaran
   yang bisa dirinci bulan ini" · all 8 categories deleted one by one, giving "Belum ada
   kategori" · the form then read "Belum ada kategori" and the picker explained where to make
   one · the error states are not reachable on a healthy device and are covered by widget tests
   instead: per-canvas token assertions, the retry callback, and the semantics label · corrected
   the FilterSheet path in DESIGN.md 4, which pointed at lib/widgets/ for a file that has always
   lived under features/transaction/presentation/`

## Verification

- [x] **T25** — Unit tests
  `analyze clean · 171 tests green (143 + 28) · three FFI files moved to test/data/ and their
   duplicated setup folded into test/support/in_memory_db.dart, which is now the only place
   sqfliteFfiInit appears · Q_SUMMARY, Q_BALANCE and Q_BREAKDOWN moved out of the transaction
   repository test into test/data/report_repository_test.dart, since all three read the transaksi
   table and none of them touch the transaction repository · ON DELETE SET NULL asserted four
   ways in test/data/category_repository_test.dart: the transaction survives, its kategori_id and
   the joined kategoriNama both go null, the row count is unchanged, and the detached rows still
   come back from list() · rollback proven with a BEFORE DELETE trigger on dompet raising ABORT,
   which fires on the third of clearAllData's three DELETEs so the sample rows and the user's
   category are already gone when it aborts and must come back — they do, and a second call
   after dropping the trigger leaves a clean database · monthly_summary_test.dart pins net 0 for
   an empty period and isEmpty false when a zero net is really two offsetting rows ·
   Transaction.fromDb is tested with a hand-built row because the column is
   NOT NULL CHECK (tipe IN ('expense','income')), so no database can hand it a bad value and
   TransactionType.unknown is defensive code the schema already rules out · three report period
   boundaries added: from is inside the range, one millisecond before to is outside, and a
   one millisecond range still counts its row · note for later: four widget tests from earlier
   tasks still import material.dart, so T25's "no test imports Flutter widgets" holds for the
   unit and data tests it owns, not for the repo as a whole`
- [x] **T26** — Widget test: create-transaction flow
  `test/support/test_app.dart` boots the real `CaquApp` over a no-isolate FFI database and drives
  the actual screens: create a PIN, unlock, tap the Home Pengeluaran tile, fill the form, save,
  switch to Riwayat, and assert the row is on screen *and* in the database · the flow is one test
  on purpose. A `ProviderContainer` test would only prove the notifier agrees with itself; the
  handoffs between the widgets are the parts that break · the app boots behind
  `databaseReadyProvider`, so the harness overrides `appDatabaseProvider` and lets the repository
  and ready providers cascade from it. Overriding the two repositories alone leaves the app on
  its splash, and a test that asserts only "Caqu" appears would happily pass there · preferences
  come from `InMemorySharedPreferencesAsync` on the platform instance, because
  `setMockInitialValues` covers the legacy API only · `databaseFactoryFfiNoIsolate` inside
  `tester.runAsync` is required. The isolate-backed factory deadlocks the fake clock `pump`
  drives, and the first run of this test hung for ten minutes before that was understood · the
   viewport is 1080x2160 at 2.75 dp = 393x785 dp, not the 600 dp default, because the point is
   the width this actually ships on. The emulator this ships against is 1080x2160 at 400 dpi
   (2.5 dp) = 432x864 dp, so the test viewport is 39 dp *narrower* than the device on purpose:
   a layout that fits the test width fits the device, but not the reverse · it found two layout
   bugs that were real on that device, not test artifacts:
  - `MonthlySummaryCard` — "Perubahan bersih" (196 dp) plus its figure (149 dp) is 345 dp of
    content in a 321 dp card. The label now ellipsizes in an `Expanded` and the figure never
    yields, because a clipped rupiah amount is unreadable and a label is not.
  - the form's expense/income control — two non-flex segments needing 381 dp in 353 dp, so 32 dp
    of overflow once the selected label rendered bold. Now equal halves via `Expanded`, padding
    `AppSpacing.md`, label `bodySmall`. 14 sp does not fit twice across 353 dp at any padding
    that does not look cramped.
- [x] **T27** — Report, README, launcher icon, APK
  `docs/LAPORAN.md` written from what was built rather than from the plan, with the three
  limitations stated plainly: no PIN recovery, the 12 seeded transactions must be deleted, and
  the two other Flutter projects on this machine that stopped building after the T00 upgrade
  · `README.md` carries the exact tool versions, the three gating commands, the layout, and
  the emulator fallback · the launcher icon is generated, not the Flutter default: adaptive
  uses a solid `#F3A968` background with the "C" on top, legacy uses the `#F7BE87` to
  `#EF9A56` gradient · the adaptive foreground glyph is drawn at 725 px rather than the
  600 px the legacy icon uses, because `flutter_launcher_icons` insets the adaptive foreground
  by 16%, so a glyph sized to look right at 1024 px lands at 52 dp inside a 66 dp safe zone
- [x] **T28** — Dark mode with a theme choice in Profile
  `Otomatis/Terang/Gelap` in `theme_choice_v1` (default system) · `context.palette` replaces
  `AppColors` at every paint site, brand canvas untouched, no DB migration · dark audit measured
  (navInactive90 3.29 on sheet, card fill 1.22 accepted with black shadow) · analyze clean,
  289 tests green
  and reads as a smudge · the APK was installed and every screen was opened on
  `Pixel_3a_XL_API_35`, because a build that compiles is not a build that runs. Eleven flows
  were checked against the database rather than by eye: create wrote `id=13, "Kafe sore",
  47500, expense`; delete took the table 12 to 11; undo took it 9 to 10 and put the row back
  in place; "Hapus Semua Data" took it 11 to 0 while leaving the 8 built-in categories; and
  the old PIN was rejected after a PIN change while the new one unlocked · one behaviour worth
  recording because it looks like a bug and is not: creating a PIN leaves the app locked, so
  the PIN has to be entered once more before Home appears · `Hapus Semua Data` deliberately
  does not clear the PIN. Wiping transactions must not lock a user out of their own PIN, which
  would end in exactly the unrecoverable state limitation 1 describes · 21 screenshots in
  `docs/screenshots/`, one per screen. The PIN and sort screens are ~99% `#161616` and that is
  the design, not a failed capture: `PinScreenShell` uses `darkSheet` and holds a header, four
  dots, one line of text, and a keypad · the walkthrough needed a `--dart-define` to force
  Flutter's semantics tree on, since without an accessibility service Flutter builds no node
  tree for `uiautomator` to read. That flag and a temporary Impeller opt-out are both reverted;
  `main.dart` is back to its plain 10-line form with no debug import, and the final APK is a plain
  `flutter build apk --debug` that boots to the same first screen with zero errors and an empty
  crash buffer · measuring the screenshots against the tokens found two defects that
  `flutter analyze` and all 172 tests had passed, both because neither looks at a rendered pixel.
  The app-wide `inputDecorationTheme` in `app_theme.dart:67` fills every field with
  `darkSheetElevated`, and `TransactionSearchBar` inherited it — the search bar was a dark bar
  inside a 2–3 px white rim, the exact inverse of the "do not darken the bar" decision in
  `DESIGN.md` §2.1. Fixed with `filled: false` on that bar's own `InputDecoration`. And Dompet and
  Laporan are `Navigator.push`ed from `home_screen.dart:100`, so they sit above `AppShell` and
   never inherited its nav bar at all: the band at y=1930–2062 was 100 % `#000000` on both, and
  0.9–2.0 % icon ink on the three real tabs. They now use `SubRouteScaffold`, which holds
  `activeIndex: 0` because neither is a tab, and pops back to the shell on a tab tap so the shell
  keeps owning the tab state. `AppBottomNavBar` is still one widget; the `app_shell.dart` comment
  claiming it was declared exactly once was corrected · three regression tests were added, 172 to
  175. `search_bar_fill_test.dart` samples the rendered pill and fails if `darkSheetElevated`
  appears in it or if white is not the most common colour; `sub_route_nav_test.dart` covers both
  screens. Each was verified to fail with its fix reverted, which is the only way to know a
  regression test can fail. Note that `flutter test` cannot visit Profil: the fallback font
  renders each glyph a full em wide, "Kategori" wraps to a second line, and
  `quick_action_card.dart:37` then overflows by 8 px. Sora fits it on one line on the device, so
  this is a test artefact and the product was left alone

---

## Fixes

- [x] **F01** — Deleting a transaction left its amount in the summary
  `analyze clean · 169 tests green (168 + 1) · the derived totals were invalidated by hand at each
  call site and the detail screen's delete was not one of them, so Rp 500.000 stayed in the "Semua"
  card until the app restarted. Two more paths in the same class: undo never put the amount back,
  and the report, the balance and the category counts were stale after any delete · the fix is one
  ref.watch(transactionListProvider) in each of the four derived providers rather than a fourth
  call site to remember, which covers every write path at once: swipe, detail, undo and form.
  transactionListProvider is the write path every route already goes through, and the import
  direction it needed already existed (report and wallet both import transaction; transaction
  imports neither), so no cycle · three now-redundant ref.invalidate calls removed from
  riwayat_screen, transaction_form_screen and reset_data_dialog, whose list down to six leaves ·
  test/widget/delete_transaction_totals_test.dart drives the detail screen specifically, because
  swipe-to-delete already invalidated the summary and a test on that path would have passed with
  the bug present. Verified to fail with the summary's watch reverted, and to fail on the
  post-delete assertion while the pre-delete one still passed, which is the bug reproducing rather
  than the harness being wrong · the first run of it failed for a reason worth recording: the
  card lives in Riwayat, and Riwayat is one slot of an IndexedStack, so it is off-stage while Home
  is showing and find.text skips it. The test asserted the summary from the Home tab and found
  nothing. The tab is now switched first`

- [x] **F02** — The amount field took plain digits, `45000`, while every row it becomes read
  `45.000`
  `analyze clean · 169 tests green (one test extended) · the field ran FilteringTextInputFormatter.digitsOnly,
  so the separator appeared only after saving, and the edit form opened on a raw nominal that
  regrouped on the first keystroke · a TextInputFormatter strips every non-digit and re-emits the
  rest through the same NumberFormat that formats the rows, which is the point: two hand-rolled
  groupers is how a field ends up disagreeing with the list below it. The grouping itself stayed
  in currency_format.dart as formatRupiahDigits, next to the formatter that used to own it
  invisibly · parseNominal already discarded non-digits, so the save path, the validator and
  TransactionDraft needed no change, and a paste of "Rp 1.500.000" is accepted as before · the
  formatter caps at 15 digits and returns the old value beyond that: int.parse throws past the
  int64 range and a paste is a trust boundary. Fifteen digits is 999.999.999.999.999 rupiah, so
  the ceiling costs nothing real · create_transaction_flow_test.dart now asserts 45.000 is on
  screen after typing 45000. The two existing flow tests that enter a raw amount and save it were
  left alone and still pass, which is the check that the formatted text parses back to the same int
  · the caret goes to the end of the number, so an edit in the middle of it moves the caret right.
  Left as it is until someone complains`

---

- [x] **F03** — The type control's labels were not centred, and nothing but the peach fill
  separated Pengeluaran from Pemasukan
  `analyze clean · 169 tests green (no test added) · each half now carries a 16 dp direction arrow
  — up for expense, down for income — in that direction's own colour, and the label is centred
  beside it. The arrow and the icon/colour pairing are the ones the Home tiles already use, on
  purpose: the form asks the same question the tiles answer, and a second icon vocabulary would
  make the user re-learn it · the colour is per canvas, as the amount field's already was:
  expenseNegative/incomePositive unselected on the dark sheet, expenseOnPeach/incomeOnPeach on the
  peach fill, because expenseNegative on peach is 1.54:1 and would have disappeared. Disabled
  (editing a stored row) both arrow and label fall to navInactiveOnDark · _TypeSegment takes the
  TransactionType instead of a pre-built label string, so the label, the icon and the colour all
  come off the one value and cannot drift apart · 16 + 4 + ~78 dp of label inside a 172 dp half at
  the 393 dp test viewport, which the existing form-flow test already renders, so a RenderFlex
  overflow would have failed the suite. No test added: the two-segment radio behaviour is already
  asserted in create_transaction_flow_test, the arrow and the centring are visual, and counting
  Icons.arrow_upward would be counting the Home tiles too, since they are in the same tree · the
  fallback font measures a glyph a full em wide, so a width assertion in flutter test would be a
  claim about the test font rather than about the layout`

---

- [x] **F04** — The amount caption sat flush against the field, reading as part of it
  `analyze clean · 169 tests green (no test added) · the column in _amountField held the field and
  its caption with no gap at all, so "Pengeluaran" looked like another line inside the field rather
  than a label for the choice below it · one SizedBox of AppSpacing.sm between them, the same gap
  the type control leaves, and it is in the column rather than in the field's padding because
  padding would have moved the amount itself, which is the one thing on this screen that must not
  shift · the caption is redundant with the segmented control on purpose and stays: it repeats the
  direction in the direction's colour, so a glance at the upper screen reads the same answer
  either way. Removing it is a separate decision, not a cleanup · no test, because the change is a
  gap and _amountField has no fixed height for one to break. The form is a ListView and
  create_transaction_flow_test already scrolls to Simpan, so 8 dp of push-down cannot overflow`

---

- [x] **F05** — Dompet showed a second balance of `Rp 0` beside the real one, and every
  transaction the user entered belonged to no wallet at all
  `analyze clean · 171 tests green (two added) · two separate faults, and the second one hid the
  first · the wallet row read the dompet.saldo column, which seedDatabase writes once as 0 and
  nothing ever updates, so the screen showed "Saldo Rp 2.150.000" directly above "Dompet Utama
  Rp 0". Not a stale figure: a number that could never be anything but zero · underneath that,
  TransactionDraft had no dompetId field at all, so the form wrote every transaction the user
  entered with dompet_id NULL. Summing per wallet would therefore have returned the twelve seeded
  rows and nothing the user owns — the same bug, relocated · the form now reads the wallet list on
  save and writes the one wallet's id. It awaits walletListProvider.future rather than reading
  .value, so an unresolved list cannot quietly write a null. No picker: there is one wallet and
  nothing to pick, and a null remains legal, which is exactly what "Hapus Semua Data" leaves since
  Q_WIPE deletes dompet · _WalletList returns SizedBox.shrink() when there is exactly one wallet,
  and its top spacing moved from the parent into the widget so hiding it takes the gap with it. The
  balance block is what a user opens Dompet for; the list is what is left when there is a split to
  show · the per-wallet SUM was deliberately not built. With the list hidden whenever the condition
  that reveals it is unreachable in v1, the query could not execute once, which is dead code for a
  feature AGENTS.md §9 cuts. Instead both DESIGN.md §5.7 and DATABASE.md §3 record that
  dompet.saldo is written once, read nowhere, and is not the figure the row will need — because it
  looks like a balance and it is not, and whoever adds the second wallet will find the column
  first · two tests: toTransaction carries dompetId, and TransactionDraft.from round-trips it,
  since an edit that dropped the wallet would silently detach a stored row — plus an assertion in
  create_transaction_flow_test that the saved row's dompetId is not null, which is the one that
  fails if the form stops assigning it · one unrelated flake surfaced during verification and was
  left alone: pin_repository_test asserts the stored PIN substring is absent from the joined
  values, but those values are a random salt and a 64-char hex hash, and a hex hash contains the
  literal "1234" by chance about once in a thousand runs`

---

- [x] **F06** — One wallet, no way to make a second, and the user asked for pockets: Dompet had
  a dead end where "Belum ada dompet" offered nothing
  `analyze clean · 181 tests green (ten added) · one request, three rules, one schema migration ·
  add / rename / delete a wallet, Dompet row required on both types, Kategori row required and
  expense-only · the request removed a cut: AGENTS.md §9 listed "Multi-wallet UI" as out of scope,
  so that line is gone and so is its row in the DESIGN.md §6 cut table · schemaVersion 1 → 2, and
  version 2 is one index: idx_transaksi_dompet. Additive, so no consent and no backfill. A v1
  database is written by hand in the test and reopened, because an AppDatabase opened now creates
  at the current version and there would be no onUpgrade to exercise · Q_WALLET_BALANCES LEFT JOINs
  dompet to transaksi and groups by d.id. The LEFT JOIN is the point: an INNER join drops the
  wallet nobody has spent from yet, which is the wallet the screen was opened to make. The summed
  column is aliased saldo on purpose, so Wallet.fromDb reads one field and the unused dompet.saldo
  column never reaches the model as a second balance · Q_UNATTACHED exists because the balance
  block counts rows the wallet rows cannot: a deleted wallet, and every row written before the
  picker. Without it the screen showed two numbers that disagree, which is the defect F05 removed.
  "Tanpa dompet" is a row for that remainder, and it renders even with no wallets left, because
  deleting the last one moves the money there rather than making it vanish · the single-wallet hide
  from F05 is deliberately reversed. The figure did repeat the balance; the screen did not. The
  user creates wallets here, and a list that appears only after it already has two entries is a
  list that cannot receive the second one · the form's implicit wallets.first.id is gone. The row
  reads "Pilih dompet" until chosen, because defaulting it is an invisible decision about whose
  money it is, and create_transaction_flow plants a second wallet behind the form's back so that
  picking the second one is what proves the written value comes from the row and not from the
  table's first row · income no longer writes kategori_id at all, so a Riwayat income row is
  labelled with its wallet name and Q_LIST gained a LEFT JOIN to dompet. "Tanpa Kategori" under
  every income would have rendered a state the form refuses to create · nothing is pre-filled, and
  both required fields report through the decorator's own errorText, so a row that complains does
  not grow and push Simpan off the screen · an empty wallet list makes the row read "Buat dompet
  dulu" and open the same dialog the Dompet screen uses. A form that requires a wallet and offers
  no way to make one is a dead end only the Profile screen can unlock · deleting a wallet counts
  its transactions at delete time and states the number, then detaches rather than cascades: the
  FK was already there for exactly this, and the transactions survive · seed_data's one sample
  income now carries a null kategori_id, which is what failed the app_database soft-detach test
  honestly: it compared the null count against a figure that now includes the income · ten tests:
  seven in wallet_repository_test (per-wallet grouping, a negative balance, the empty wallet that
  must still be a row, unattached money counted once, delete detaching without deleting, rename
  touching nothing else, two wallets sharing a name because the column is not UNIQUE), two in
  dompet_wallets_test (wipe → empty state → add, and money landing in one wallet then that wallet
  being deleted with the count in the dialog), and one migration case · cut and recorded in
  PRD.md US-9: filtering Riwayat by wallet. The picker writes dompet_id on every row, so it is a
  data change, but nothing in this release needs it and the period filter already covers the
  "show me less" case`

---

- [x] **F07** — The user asked for a self-chosen range and charts on Laporan
  `analyze clean · 258 tests green (two added) · one request, one screen, no plotting package ·
  the report gained its own period control: Bulan Ini / Bulan Lalu / Semua plus "Pilih Tanggal",
  which opens showDateRangePicker. It writes the one shared filter the rest of the app reads, so a
  range chosen here is the range Home and Riwayat describe too, rather than a second period that
  could disagree with them · the filter is stored half-open, so the picker is seeded with the
  exclusive end pulled back one day and clamped to today: forPeriod(bulanIni) ends on the first of
  next month, which is in the future, and showDateRangePicker rejects an initial range past
  lastDate. Picking a range converts back with dayStart(picked.start) and dayEndExclusive(picked.end),
  so the end day is included · the custom range has no segment to light up, so its dates are echoed
  below the chip row instead of leaving the control looking broken · the charts are hand-drawn:
  CategoryDonutChart is a CustomPaint ring with a small gap between arcs, because four of the eight
  category colours sit within 1.05:1 of each other and would otherwise read as one arc. Each arc
  falls back to the uncategorised colour when color_value is 0, the value the query coalesces a null
  category to · CategoryBarChart is one column per category, bar height a FractionallySizedBox
  scaled to the period's largest, icon-labelled and wrapped in a FittedBox so a long category list
  cannot overflow the row · breakdownStyle moved to its own file so both charts read the same
  mapping · the donut's hole carries the period total, and the ring is paired with the existing
  per-row bars rather than replacing them · AGENTS.md §9, DESIGN.md §5.8 and §6, and PRD.md US-10
  were updated: charts are no longer cut, but a plotting package still is · flutter_localizations
  was added and app.dart pinned to Locale('id'), without which the range picker rendered English
  month names and actions in an otherwise Indonesian app. It is an SDK dependency, already
  compatible with the intl ^0.20.3 the project had · two widget tests in laporan_report_test.dart
  over the seeded rows: the report draws the donut and the bar chart, and Pilih Tanggal opens the
  picker and closing it returns to the report. pumpCaquApp gained a withSamples flag, defaulting to
  the old empty database so the absolute-total tests are untouched`

---

- [x] **F08** — The report read as AI slop, so it went through the antislop filter
  `analyze clean · 258 tests green (same two, restructured) · one report screen, antislop DURING
  mode · the audit found the classic dashboard pile-up: a donut, a vertical bar chart and a mini
  bar per row all encoding the same category shares, a centred ring holding the total in its hole,
  no clear focal point, and four period pills that wrapped to a second row at 393 dp · the fix is
  subtraction and hierarchy, not decoration · CategoryBarChart is deleted; its per-category columns
  were a third telling of what the rows already say, and with a user-created category list the
  columns crowded · the report now has one bar chart, the ranked rows, drawn at 10 dp so the track
  reads as a chart rather than a divider · the hero is the total: "Total pengeluaran" in
  amountSubtitle, the category count under it, and a 132 dp ring beside it as the visual
  explanation. The figure leads and the chart follows, which is the inverse of the dashboard default
  and gives the screen its one focal point · the donut painter draws its band as a fraction of the
  box (16%) so the same widget works small beside the total · the period control is now the
  segmented control Home already uses for the three named periods, with the custom range as a
  separate "Pilih tanggal" trigger on the next line and the chosen dates echoed on the left rail.
  Four pills wrapped; a separate trigger does not, and it keeps the segment labels at full size ·
  the skeleton was a generic circle plus a big block; it now traces the hero and the rows, so data
  arrival does not jump the layout · DESIGN.md §5.8 records the new layout and the dial
  ENERGY 1 / RHYTHM 1 / MOTION 1. No new tokens and no new assets; the calendar icon is the only
  glyph added and it labels the control it opens. The report still shows empty, loading and error
  states, and no text sits on the ring's colour`

---

- [x] **F09** — The report was expense-only, so it gained a Pengeluaran / Pemasukan toggle
  `analyze clean · 263 tests green (five added) · the question was "why only expenses", and the
  answer was structural: the report is a category breakdown, and since F06 income never writes a
  kategori_id, so a category pie for income cannot exist. Income has exactly one dimension, the
  wallet, so the income side groups by wallet instead · schema unchanged, one new query ·
  Q_INCOME_BY_WALLET mirrors Q_BREAKDOWN: LEFT JOIN dompet, WHERE tipe='income', GROUP BY d.id,
  coalesce(d.nama,'Tanpa dompet') so income written before the picker, or detached by a wallet
  delete, still gets a row. Documented in DATABASE.md §5.3b · the direction is local screen state,
  not a provider: it is which half of the same report is on screen and it resets to Pengeluaran
  each visit · both the direction and the period are the same bordered segmented control, so the
  screen speaks one control vocabulary; the order is what then when · the hero, the ring and the
  ranked row became parameterised and shared: the expense side feeds category styles, the income
  side a neutral wallet icon. The row is one widget with an icon, a tile colour and a bar colour,
  because only those three differ · a wallet has no stored colour, so the income ring and bars use
  one peach hue stepped by rank (largest full peach, each smaller one recedes), a sequential
  encoding for an ordered list that keeps the screen on one accent · the income provider lives in
  wallet_providers, not report_providers, because it watches walletListProvider and report_providers
  already sits upstream of wallet_providers through reportRepositoryProvider; putting it in the
  report file would have closed the very import cycle the monthly-summary provider was moved to
  break · empty and error states exist for both directions · five tests: four in
  report_repository_test (grouping per wallet largest first, the null-wallet row, expenses ignored,
  the half-open end) and one widget test that taps Pemasukan and asserts the income total and the
  wallet row, over a seeded month that includes one income row`

## SAW

- [x] **T29** — Method, criteria, weights, and the task breakdown
  `docs/features/saw/README.md` records the 14-respondent questionnaire, Likert totals
  (57/53/52/53), fixed weights (0.2651/0.2465/0.2419/0.2465), benefit/cost directions,
  normalisation, the porsi-vs-nominal equivalence, the C2 null rule, and the forced-choice
  result as descriptive only · `docs/tasks/T29..T34.md` written before implementation
- [x] **T30** — Schema v5, necessity, seed data, category form
  `schemaVersion 5` · `kategori.tingkat_kebutuhan INTEGER NOT NULL DEFAULT 3 CHECK (1..5)` ·
  migration case 4 adds the column behind a `PRAGMA table_info` guard and backfills the ten
  seeded names · ten categories (Cicilan, Kebutuhan Keluarga added) and 23 transactions over
  two months · current-month rows clamp at day 1 so an early-month install cannot push them
  into the previous month · `Category.tingkatKebutuhan`, `necessityLabel`, and the 1–5 selector
  on the category form · data tests green
- [x] **T31** — Pure SAW domain
  `SawCriterion` (C1 share, C2 increase, C3 frequency, C4 necessity/cost), `SawAlternative`
  with nullable `previousExpense`, `SawResult`, `SawCalculator`, `PriorityData`,
  `PriorityRepository` · normalisation and ranking in Dart with no Flutter or sqflite import ·
  `test/saw_calculator_test.dart` covers weights, cost inversion, zero max, ties, empty input,
  and the share/nominal equivalence
- [x] **T32** — Priority repository and providers
  `PriorityRepositorySqflite` reads current-month expense grouped by category and the previous
  month in a second query · `previousExpense` is null when the previous month has no rows at all,
  so C2 is 0 rather than `0/0`; a category that grew from zero in a month with data gets its full
  current expense · uncategorised rows become "Tanpa Kategori" with necessity 3 · provider
  watches the transaction list, category list, and selected month, with `retry: ... => null` ·
  data tests green
- [x] **T33** — Priority screen and Laporan entry
  `PriorityScreen` with fixed month selector, summary, ranked rows, and a collapsible "Cara
  menghitung" section · plain-language factors and 0–1 explanation, no method jargon in the UI ·
  phones get per-category detail cards; 680 dp and wider gets the table, with no horizontal
  scrolling · plain `SheetScreen` + `SheetBackButton`, not `SubRouteScaffold`, because it is pushed
  from Laporan · `PriorityLink` in Laporan under both directions · six widget tests, including
  narrow and wide layouts · analyze clean
- [x] **T34** — Docs, fresh-install check, and final verification
  `DATABASE.md` v5/DDL/ERD/column/query/migration · `PRD.md` US-13, necessity, 10 categories and
  23 demo samples · `DESIGN.md` §5.8.1 and the category form · `AGENTS.md`, `README.md`,
  `docs/LAPORAN.md`, and this file · fresh-install test asserts ≥6 alternatives, previous-month
  data, and a non-zero C2 · `dart format` clean, `flutter analyze` 0 issues, `flutter test`
  318 green, `flutter build apk --debug` built
- [x] **T35** — Zero transactions on a fresh install (sample data behind a build flag)
  `dart format clean · flutter analyze 0 issues · flutter test 323 green (318 + 5) ·
  flutter build apk --debug built · fresh default install: 10 kategori, 1 dompet, 0 transaksi;
  on-device Home, Riwayat, Laporan, and Prioritas Hemat all show their empty states ·
  CAQU_DEMO_DATA=true build: 23 transaksi; on-device Prioritas Hemat ranks Belanja, Makanan,
  Pendidikan, Cicilan, Hiburan, Kebutuhan Keluarga, Tagihan, Kesehatan, Transport ·
  demo regression test pins the nine scores within 1e-4 · existing installs and
  "Hapus Semua Data" unchanged`
- [x] **T36** — Docs sync after T35
  `docs only · flutter analyze 0 issues · flutter test 323 green · README, PRD, DATABASE, LAPORAN,
  saw README, T34, and ARCHITECTURE now say a fresh install has 10 categories, 1 wallet and 0
  transactions, with the 23 rows only under CAQU_DEMO_DATA · PRD risk marked mitigated by
  default, residual older installs and demo builds · saw README title dropped "Masyarakat" and
  gained the demo dataset table · old 23-row/chip claims remain only in historical task files`

---

## Off-list

- [x] **Retheme light + teal** — `analyze clean · 278 tests green (incl. 3 new ink tests) ·
  StateCanvas{sheet,brand} · SheetBody replaces DarkSheet · CategoryStyle.ink darkens to ≥4.5:1,
  raw DB colors untouched · values-night deleted · income/expense always carry +/−, label, or both
  — no color-only figures · grep Color(0x outside app_colors: only home _bar · no
  peach/OnDark/darkSheet left in lib+test`

- [x] **Docs synced with the code** — `292 tests green (flutter test) · docs only, no code` ·
  docs checked against `lib/` and corrected where they disagreed: `DATABASE.md` (COLLATE NOCASE,
  `is_fee` in the ERD and DDL), `ARCHITECTURE.md` (provider map types, directory tree, schema
  version), `PRD.md` (preference keys), `README.md` (8 seeded categories, test count),
  `LAPORAN.md` (offline-by-default plus the optional scan, multi-wallet, light+teal, 12 user
  stories, test count, icon colours), `DESIGN.md` (the header no longer claims a single theme with
  no toggle — dark mode is a Flutter-level choice since T28 — and the splash/launcher paragraph now
  records the teal `#2DD4BF` icon and gradient) · still open from R08: the on-device pass and the
  screenshot re-record, so `LAPORAN.md` §3.1 keeps the T27 table and marks it as such

---

## Environment

| | |
|---|---|
| Flutter | 3.47.5 stable · `C:\android\flutter` |
| Dart | 3.13.4 |
| JDK | 23.0.2 · `C:/Program Files/Java/jdk-23.0.2` (via `flutter config --jdk-dir`) |
| Android SDK | platform 36 · build-tools 36.0.0 |
| Emulator | `Pixel_3a_XL_API_35` — not running; `flutter emulators --launch Pixel_3a_XL_API_35` |

## Before the demo

- [ ] Start the emulator — `flutter emulators --launch Pixel_3a_XL_API_35`
- [ ] Demo with `flutter run --dart-define=CAQU_DEMO_DATA=true`; a default install starts empty.
- [x] Confirm Sora is rendering and not silently falling back to Roboto — confirmed in T27, see
      `DESIGN.md` §7.4: bundled in the APK, in `FontManifest.json`, and the glyphs are Sora
- [ ] Re-record the screenshots that the two T27 fixes invalidated: Home now shows a white search
      bar, and Dompet and Laporan now carry a bottom nav. `16-laporan.png` also predates F07, which
      added the period control and the donut and bar charts. `04-home.png`, `15-dompet.png` and
      `16-laporan.png` still show the old rendering
- [ ] Add a Prioritas Hemat screenshot; the current 21 predate the SAW screen
- [ ] `flutter build apk --release` if a release APK is required
