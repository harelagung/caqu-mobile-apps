# ARCHITECTURE — Caqu

Read this before touching `lib/`. For what to build, see `docs/tasks/`. For what it should look
like, see `docs/DESIGN.md`.

## 1. Shape

Three layers per feature, with a hard rule between them: **`domain` knows nothing about the
outside world.** It holds models, repository interfaces, and use cases, and imports neither
Flutter nor sqflite. That is what makes the business rules testable without booting a widget
tree or a database — which is most of the value of the `domain` layer.

```
presentation  ──depends on──▶  domain
      │                            ▲
      └──depends on──▶  data ──────┘
```

`data` implements what `domain` declares. `presentation` drives `domain` and is the only layer
that imports Flutter widgets. Nothing points back up.

```
lib/
  design/                     tokens, no logic
    app_colors.dart           the light values, including the eight category colours
    app_palette.dart          light and dark token pairs; widgets read `context.palette`
    app_text_styles.dart      the nine text styles
    app_spacing.dart          spacing steps, radii
    app_theme.dart            ThemeData assembled from the three files above
    category_style.dart       the 40 icons and the category-to-colour pairing

  core/
    db/
      app_database.dart       open, onCreate, onUpgrade, transaction helper
      seed_data.dart          11 categories, 1 wallet; 90 demo rows with CAQU_DEMO_DATA
    utils/
      currency_format.dart    int rupiah to "Rp 1.200.000"
      thousand_separator_formatter.dart  groups digits as they are typed
      date_format.dart        epoch millis to Indonesian labels, day grouping
      necessity_format.dart   1–5 necessity labels
      app_version.dart        the pubspec version string for the Profile caption

  features/
    auth/
      domain/                 pin_repository.dart, profile_repository.dart,
                              theme_repository.dart
      data/                   pin_repository_shared_prefs.dart,
                              profile_repository_shared_prefs.dart,
                              theme_repository_shared_prefs.dart
      presentation/           auth_providers.dart, lock_screen.dart, create_pin_screen.dart,
                              change_pin_screen.dart, profile_screen.dart,
                              reset_data_dialog.dart, theme_choice_sheet.dart, about_sheet.dart
    category/
      domain/                 category.dart, category_repository.dart
      data/                   category_repository_sqflite.dart
      presentation/           category_providers.dart, category_list_screen.dart,
                              category_form_screen.dart
    transaction/
      domain/                 transaction.dart, transaction_item.dart, transaction_repository.dart,
                              transaction_filter.dart, transaction_draft.dart,
                              monthly_summary.dart, deleted_transaction.dart
      data/                   transaction_repository_sqflite.dart
      presentation/           transaction_providers.dart, home_screen.dart,
                              riwayat_screen.dart, transaction_detail_screen.dart,
                              transaction_form_screen.dart, transaction_items_page.dart,
                              filter_sheet.dart, sort_sheet.dart
    wallet/
      domain/                 wallet.dart, wallet_repository.dart
      data/                   wallet_repository_sqflite.dart
      presentation/           wallet_providers.dart, dompet_screen.dart, wallet_name_dialog.dart
    report/
      domain/                 category_breakdown.dart, wallet_breakdown.dart
      data/                   report_repository_sqflite.dart (aggregation SQL)
      presentation/           report_providers.dart, laporan_screen.dart,
                              report_donut_chart.dart, breakdown_style.dart
    priority/
      domain/                 saw_criterion.dart, saw_alternative.dart, saw_result.dart,
                              saw_calculator.dart (pure Dart), priority_data.dart,
                              priority_repository.dart
      data/                   priority_repository_sqflite.dart (current and previous month)
      presentation/           priority_providers.dart, priority_screen.dart
    receipt/
      domain/                 scanned_receipt.dart, scan_failure.dart, image_format.dart,
                              receipt_scan_repository.dart, scan_settings_repository.dart,
                              scan_draft_mapper.dart
      data/                   receipt_scan_repository_http.dart, api_config.dart,
                              scan_settings_repository_shared_prefs.dart
      presentation/           receipt_providers.dart, scan_consent_dialog.dart, scan_source_sheet.dart

  widgets/                    shared, feature-agnostic
    app_shell.dart            the three tabs and the bar that goes with them
    app_bottom_nav_bar.dart   the bar itself
    sub_route_scaffold.dart   the bar for a screen pushed above the shell
    sheet_screen.dart         Mode B base layout: brand header, sheet body
    sheet_body.dart  category_tile.dart  monthly_summary_card.dart
    transaction_list_item.dart  profile_header.dart  quick_action_card.dart
    settings_menu_tile.dart  period_chip.dart  confirm_dialog.dart
    empty_state.dart  error_state.dart  loading_state.dart
    icon_text_row.dart  undo_snackbar.dart
    pin_screen_shell.dart  pin_dots.dart  pin_keypad.dart
```

## 2. Provider map

Every provider is hand-written. There is no `riverpod_generator`, no `build_runner`, and no
`.g.dart` anywhere in this project. See `AGENTS.md` §5 for why, and for the Riverpod 3 API
rules that apply.

| Provider | Type | Backing |
|---|---|---|
| `appDatabaseProvider` | `Provider<AppDatabase>` | the single `caqu.db` handle |
| `databaseReadyProvider` | `FutureProvider<void>` | opens the database; keeps its retry |
| `sharedPreferencesProvider` | `Provider<SharedPreferencesAsync>` | `shared_preferences` |
| `pinRepositoryProvider` | `Provider<PinRepository>` | shared preferences |
| `pinConfiguredProvider` | `AsyncNotifierProvider<PinConfigured, bool>` | `shared_preferences` |
| `lockedProvider` | `NotifierProvider<Locked, bool>` | in memory, flipped by the lifecycle observer |
| `profileRepositoryProvider` | `Provider<ProfileRepository>` | shared preferences |
| `userNameProvider` | `AsyncNotifierProvider<UserName, String>` | `shared_preferences` |
| `avatarColorProvider` | `AsyncNotifierProvider<AvatarColor, int>` | `shared_preferences` |
| `themeRepositoryProvider` | `Provider<ThemeRepository>` | shared preferences |
| `themeChoiceProvider` | `AsyncNotifierProvider<ThemeChoiceNotifier, ThemeChoice>` | `shared_preferences` |
| `categoryRepositoryProvider` | `Provider<CategoryRepository>` | `CategoryRepositorySqflite` |
| `categoryListProvider` | `FutureProvider<List<Category>>` | repository |
| `categoryByIdProvider` | `Provider.family<Category?, int>` | derived from the category list |
| `categoryCountsProvider` | `FutureProvider<Map<int, int>>` | aggregation SQL |
| `transactionRepositoryProvider` | `Provider<TransactionRepository>` | `TransactionRepositorySqflite` |
| `transactionFilterProvider` | `NotifierProvider<TransactionFilterNotifier, TransactionFilter>` | in memory |
| `transactionListProvider` | `AsyncNotifierProvider<TransactionListNotifier, List<Transaction>>` | repository, watches the filter |
| `transactionDetailProvider` | `FutureProvider.family<Transaction?, int>` | repository, single row |
| `transactionItemsProvider` | `FutureProvider.family<List<TransactionItem>, int>` | repository, item rows |
| `walletRepositoryProvider` | `Provider<WalletRepository>` | `WalletRepositorySqflite` |
| `walletListProvider` | `FutureProvider<List<Wallet>>` | repository |
| `unattachedBalanceProvider` | `FutureProvider<int>` | aggregation SQL |
| `balanceProvider` | `FutureProvider<int>` | derived from the transaction list |
| `incomeByWalletProvider` | `FutureProvider<List<WalletBreakdown>>` | aggregation SQL, per wallet |
| `reportRepositoryProvider` | `Provider<ReportRepository>` | `ReportRepositorySqflite` |
| `monthlySummaryProvider` | `FutureProvider<MonthlySummary>` | aggregation SQL |
| `categoryBreakdownProvider` | `FutureProvider<List<CategoryBreakdown>>` | aggregation SQL |
| `priorityRepositoryProvider` | `Provider<PriorityRepository>` | `PriorityRepositorySqflite` |
| `priorityMonthProvider` | `NotifierProvider<PriorityMonthNotifier, DateTime>` | in memory, current month start |
| `priorityDataProvider` | `FutureProvider<PriorityData>` | repository, watches transactions, categories, and month |
| `scanSettingsRepositoryProvider` | `Provider<ScanSettingsRepository>` | shared preferences |
| `receiptScanRepositoryProvider` | `Provider<ReceiptScanRepository>` | HTTP to the optional API |
| `connectivityProvider` | `Provider<Connectivity>` | `connectivity_plus` |
| `connectivityStatusProvider` | `StreamProvider<List<ConnectivityResult>>` | `connectivity_plus` |
| `scanImagePickerProvider` | `Provider<ImagePicker>` | `image_picker` |
| `scanAvailableProvider` | `Provider<bool>` | configured and online |
| `scanControllerProvider` | `AsyncNotifierProvider<ScanController, ScannedReceipt?>` | repository |
| `selectedTabProvider` | `NotifierProvider<SelectedTab, int>` | in memory |

Three providers are parameterised — `categoryByIdProvider`, `transactionDetailProvider`, and
`transactionItemsProvider`. Take the id as a constructor field (or, for a `Provider`/`FutureProvider`,
the callback's second argument) and use the `.family` modifier — do not reach for a
`Family*Notifier` subclass, those were removed in Riverpod 3.

`balanceProvider` is a synchronous `Provider` reading `transactionListProvider`. Balance is
income minus expense and is never stored, so it cannot drift out of sync with the list.

## 3. Data flow, one example

User swipes a row in Riwayat. The chain, end to end:

1. `TransactionListItem` calls `onDelete` — the screen's closure, not the widget's own business.
2. The screen calls `ref.read(transactionListProvider.notifier).softDelete(id)`.
3. The notifier snapshots the row, calls `repository.softDelete(id)`, then reassigns `state`
   with the row removed so the list updates without a second query.
4. The screen shows a `SnackBar` with an Undo action carrying the snapshot.
5. Undo calls `transactionListProvider.notifier.restore(snapshot)`, which re-inserts with the
   original id and re-sorts.

Steps 3 and 4 deliberately live in different places. The notifier does not own UI, and the
screen does not own SQL. The snapshot has to be captured before the delete, not reconstructed
after it, or undo cannot restore the original position.

## 4. Database

`app_database.dart` owns the `Database` handle — a single one, open for the process lifetime.
`sqflite` serialises access internally, and a second handle is a second connection with its own
transaction scope.

Tables are created in `onCreate` at the current schema version. `onUpgrade` is a switch on the old
version, one `case` per version introduced, each falling into the next, so the order the versions
landed stays readable.

**The schema itself is not in this document.** The DDL, the ERD, the per-column rationale, the
index rationale, the query catalogue, and the migration strategy are in
[`DATABASE.md`](DATABASE.md). This section is about how the code is arranged around the database;
that file is about what the database contains and why.

Three rules the code layer must respect:

- Everything goes through `db.transaction(...)`. No single-statement write here matters enough
  to skip it, and the moment version 2 arrives, skipping it is how a migration ends up
  half-applied.
- Deleting a category issues one `DELETE` and nothing else. The schema's `ON DELETE SET NULL`
  handles the transactions. Nulling the column by hand first would be a second source of truth
  for a guarantee the database already owns.
- Aggregations live in SQL (`SUM` with `GROUP BY`), never in Dart. Pulling a few thousand rows
  into memory to add them up is the thing that will make the list slow, and the arithmetic is
  identical either way.

`DATABASE.md` §5 names each query and says which screen runs it. The repositories implement
those queries; they do not invent their own.

## 5. Validation

Two trust boundaries, and only two:

- **Form input.** Amount must parse to an int greater than zero. Title must be non-empty after
  trimming. Date must not be after today. Category name must be non-empty and unique — the
  database has a `COLLATE NOCASE UNIQUE` constraint and the form checks it first, so the user sees
  a field error rather than a constraint violation.
- **Database reads.** A `nominal` of zero or a null `kategori_id` is a valid state, so nothing
  needs coercing. But `tipe` is a string in the column and a `TransactionType` in Dart, so the
  `fromDb` constructor must handle an unrecognised value rather than throwing. A row written by
  a future version should not crash the current one.

## 6. Testing seams

- **`domain/`** — pure Dart, tested directly. Monthly summary arithmetic, filter composition,
  rupiah formatting, date grouping, the PIN hash check, and `SawCalculator`'s normalisation and
  ranking.
- **`data/`** — tested against `sqflite_common_ffi` with an in-memory database. Real SQL, real
  constraints, no device. This is the only way to catch the `ON DELETE SET NULL` behaviour
  actually doing its job.
- **`presentation/`** — one widget test for the create-a-transaction flow, end to end, with the
  database replaced by an in-memory FFI instance. Not a component gallery. `mocktail` is
  available for the repository interface if a widget test needs a stub, but prefer the real
  in-memory database — it is faster to trust and no slower to run.

A clean install seeds no transactions, so the empty states are the default and are tested against
the default database. Tests that need sample rows opt in with `withSamples: true`.

## 7. Known external issue

`D:/android/presensi` and `D:/android/sewa_mobil` on this machine are pinned to AGP 8.7.0 /
Gradle 8.10.2 / Kotlin 1.8.22. The Flutter 3.47.5 upgrade in T00 requires AGP 9.x and
Gradle 9.x, so those two projects will not build for Android until their Gradle configuration
is raised. Not this repository's problem, but it is why the machine's `flutter` is now newer
than those projects expect.
