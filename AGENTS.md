# AGENTS.md — Caqu

Operating rules for any agent working in this repository. Read this before writing code.

## 1. Project

**Caqu** (Catatan Saku) — offline personal expense tracker for Android with a SAW-based savings
ranking. Local SQLite storage, 4-digit PIN lock. Offline by default; the only sanctioned network
use is the optional receipt scan, off in builds without `CAQU_API_BASE_URL`.

| | |
|---|---|
| Application ID | `com.caqu.app` |
| Dart package | `caqu` |
| App title (Android) | `Caqu` |
| Flutter | 3.47.5 (stable) |
| Dart | 3.13.4 |
| Min SDK | 24 · Target SDK 36 · compileSdk 36 |
| AGP / Gradle | 9.1.0 / 9.3.1 |

UI copy is **Bahasa Indonesia**. Code, identifiers, and all docs in this repo are **English**.

### Machine-specific build settings

Three things about this machine that a build will fail on without them. They are all in
`android/` already; the notes are here so nobody "cleans them up".

- **JDK 23.0.2** at `C:/Program Files/Java/jdk-23.0.2`, set via
  `flutter config --jdk-dir`. Do not point it at Android Studio's bundled JBR: the 2026.1.4
  install left `C:/Program Files/Android/Android Studio/` containing only a partial `jbr/`, and
  the complete copy is at the temporary path `Android Studio1/jbr`, which will be renamed out
  from under the config.
- **`ndkVersion = "28.0.13004108"`** pinned in `android/app/build.gradle.kts`. Flutter's
  `flutter.ndkVersion` resolves to `28.2.13676358`, which `android sdk list` does not offer on
  this machine, so AGP cannot provision it and configuration fails. The mismatch produces a
  warning that two plugins ask for 28.2 — it is a warning, and the build completes.
- **`kotlin.incremental=false`** in `android/gradle.properties`. The pub cache is on `C:` and
  this project is on `D:`; Kotlin's incremental compiler stores relative paths and dies with
  "this and base files have different roots".

Also: `path_provider` was removed from `pubspec.yaml` because nothing used it, and it dragged in
`path_provider_android` → `jni` → a CMake native build, which is what made an NDK necessary at
all. Re-adding it re-introduces all three problems above.

## 2. Commands

Run from the repo root. `C:/android/flutter/bin/flutter` is on PATH as `flutter`.

```bash
flutter pub get                    # after any pubspec.yaml change
flutter analyze                    # MUST be clean (0 issues) — this is a task gate
flutter test                       # MUST be green for tasks that touch tests
dart format --line-length 90 .     # formatting is not automatic; run before analyze
flutter run                        # debug on attached device / emulator
flutter run --dart-define=CAQU_DEMO_DATA=true   # demo build: 90 sample transactions
flutter build apk --debug          # T27 only
```

`flutter emulators` then `flutter emulators --launch <id>` to start `Pixel_3a_XL_API_35`
if no Android device is listed by `flutter devices`.

## 3. Task execution protocol

Work is defined in `docs/tasks/TNN.md`. One task per file, 28 total.

1. Read `docs/tasks/TNN.md` end to end. It lists the files to create or modify and the
   acceptance criteria. Do not start a task whose dependencies are unchecked.
2. Read `docs/DESIGN.md` if the task touches UI. Do not invent colors, spacing, or type
   sizes — they are all tokens defined there.
3. Implement. Touch only the files the task names, plus new files it implies.
4. `dart format`, then `flutter analyze`. Fix every issue. Zero tolerance.
5. If the task touches tests, also run `flutter test`.
6. Tick the checkbox for that task in `PROGRESS.md`.
7. Report what changed and what the verification output was. Do not continue to the next
   task without the user asking.

## 4. Architecture

```
lib/
  design/        app_colors.dart app_text_styles.dart app_spacing.dart
                 app_theme.dart category_style.dart
  core/
    db/          app_database.dart seed_data.dart
    utils/       currency_format.dart date_format.dart
  features/
    auth/  category/  transaction/  wallet/  report/  priority/
      domain/        models + repository interfaces + use cases (pure Dart)
      data/          sqflite / shared_preferences implementations
      presentation/  Riverpod providers + screens
  widgets/     shared, feature-agnostic components
```

### Layer rules

- `domain/` must **not** import `package:flutter/*` or `package:sqflite/*`. It is pure Dart so
  it can be unit tested without a widget tree or a database. A repository interface lives here;
  its implementation lives in `data/`.
- `data/` implements `domain/` interfaces. It may import Flutter (for `path_provider`) but must
  not import `presentation/`.
- `presentation/` may import `domain/` and `data/`, never the reverse.
- `widgets/` must not import anything from `features/`. If a component needs feature data, pass it
  in as a parameter.
- A screen may only reach the database through a repository. No `Database` import in
  `presentation/`.
- **Do not import `package:sqflite/sqflite.dart` in a file that deals with `Transaction`.**
  `sqflite_common` exports its own `Transaction` type and the two collide. The repository files
  do not need the import at all — every sqflite type there comes through inference from
  `AppDatabase.database`. If a file genuinely needs it, use `hide Transaction`.

### Naming

| Thing | Convention | Example |
|---|---|---|
| File | `snake_case.dart` | `transaction_repository.dart` |
| Class / enum | `PascalCase` | `TransactionRepository`, `TransactionType` |
| Variable / field | `camelCase` | `totalExpense` |
| Constant | `lowerCamelCase`, top-level | `spacingMd` |
| DB table / column | `snake_case` | `created_at`, `kategori_id` |
| Riverpod provider var | `<thing>Provider` | `transactionListProvider` |
| Test file | mirrors source, `_test` suffix | `currency_format_test.dart` |

One file per class, except tight value-type pairs (model + its enum, widget + its small private
sub-widgets) which may share a file.

## 5. Riverpod 3 rules

The project is on **Riverpod 3.4.3**. The 3.0 release removed or moved a lot of API. Getting
these wrong does not compile — that is the good case. Follow the rules anyway.

- **Providers are written by hand.** No `riverpod_generator`, no `build_runner`, no `*.g.dart`.
  Declare `final xProvider = AsyncNotifierProvider<X, T>(X.new);` explicitly.
- **`Ref` has no type parameter.** `Ref`, not `ProviderRef<T>` / `FutureProviderRef<T>`.
  All `Ref` subclasses are gone.
- **Never use `StateProvider`, `StateNotifierProvider`, or `ChangeNotifierProvider`.** They are
  legacy in 3.x and live behind `package:flutter_riverpod/legacy.dart`. Use `Notifier` /
  `AsyncNotifier` instead.
- **No `AutoDispose*` classes.** `AutoDisposeNotifier` → `Notifier`. Disposal behavior is
  configured on the provider, not via a cloned class.
- **No `Family*Notifier`.** For a parameterised provider, take the argument as a constructor
  field on the notifier and use the `.family` modifier on the provider if needed.
- **After every `await` inside a notifier method, check `ref.mounted`** before using `ref`
  again. In Riverpod 3 a disposed `Ref` throws instead of silently misbehaving. An `await` is
  enough to let the provider be disposed.
- **Providers are paused when scrolled out of view.** If a provider must keep running while its
  listener is off-screen, wrap the consumer in `TickerMode(enabled: true)`. Prefer not needing
  this.
- **Errors surface as `ProviderException`.** When catching a specific exception type from a
  provider, catch `ProviderException` and check `e.exception`. Reading through `AsyncValue.error`
  still gives the original type and is usually simpler.
- **Automatic retry is on by default.** A provider that throws will retry forever. Set
  `retry: (count, error) => null` on any provider that is expected to fail as a normal outcome.

### State shape

Providers expose `AsyncValue<T>`. Screens branch on `AsyncValue` with `when` /
`whenData` / `loading` / `error` — do not read `.value` on a loading or errored value.

`AsyncValue` is now filtered with `==` for all providers. Plain Dart objects compared with `==`
will suppress rebuilds they should not. If a notifier emits mutable objects, override
`updateShouldNotify` to return `true`.

## 6. Code style

- **Do not write comments.** No `//` explaining what the code does, no section banners, no
  doc comments on obvious members. If a piece of logic is genuinely non-obvious and the
  reason cannot be encoded in a name or a type, one short comment explaining *why* is
  acceptable. Anything more is noise.
- No unnecessary abstraction. No interface with a single implementation that exists only for
  "testability" — test against the real thing. No factory, no strategy pattern, no config
  for a value that never changes.
- Do not add a dependency to solve something the standard library already solves.
- Prefer deleting over adding.
- Money is an `int` (rupiah, no decimals). Never `double`, never a formatted string in the DB.
- Dates are stored as `int` epoch milliseconds, UTC. Format for display only at the UI edge.
- Validation at trust boundaries — user input in forms, and every value coming back from the DB.
- Never log secrets. The PIN is stored as a SHA-256 hash plus salt; neither the hash nor the
  raw PIN may appear in a log or an error message.

## 7. Design tokens

`docs/DESIGN.md` is the source of truth. Every color, text style, spacing step, and radius
comes from `lib/design/`. If a needed value is not in there, add it to `DESIGN.md` first, then
use it.

Non-negotiable: text must meet WCAG AA on its background (4.5:1 for body, 3:1 for large text
and UI icons). The three coral-on-dark tokens in `DESIGN.md` exist because the obvious
alternatives failed contrast — do not "fix" them back.

## 8. Database schema

`docs/DATABASE.md` is the source of truth for the schema — DDL, ERD, per-column rationale,
index rationale, the named query catalogue, and the migration strategy. Not `PRD.md`, which
states what the data means but not how it is stored.

Two of its constraints are easy to break by accident and expensive to notice:

- **`ON DELETE SET NULL` is the soft detach.** Deleting a category issues one `DELETE`. Do not
  null `kategori_id` by hand first — that duplicates a guarantee the database already owns and
  opens a window where neither is true.
- **`AUTOINCREMENT` is what makes undo work.** Undo re-inserts with the original id. A plain
  `INTEGER PRIMARY KEY` can hand a deleted id to a different row, and the restored transaction
  lands in the wrong place.

Do not add a table, column, or index without adding it to `DATABASE.md` first, and say which
query needs it.

## 9. Out of scope for v1

Do not implement any of these. They were deliberately cut, not forgotten.

- Budget / anggaran feature
- CSV or PDF export
- A charting library — the report screen draws its donut from `CustomPaint` and its bars from layout (`FractionallySizedBox` / `Expanded`). Do not add a plotting package for it.
- Push notifications
- Search history
- The `transfer` transaction type — only `expense` and `income`
- Cloud sync and auth

The optional receipt scan is in scope; see `docs/features/receipt-scan/`.

## 10. Known external issue

`D:/android/presensi` and `D:/android/sewa_mobil` are other Flutter projects on this machine
pinned to AGP 8.7.0 / Gradle 8.10.2 / Kotlin 1.8.22. The Flutter 3.47.5 upgrade in task T00
broke their Android builds — they need AGP 9.x and Gradle 9.x. Out of scope for this repo.
