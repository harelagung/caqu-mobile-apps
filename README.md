# Caqu — Catatan Saku

An offline personal expense tracker for Android. Everything lives in a local SQLite database, the
app is gated behind a 4-digit PIN, and it makes no network calls at runtime.

Built as a CRUD coursework submission. The design rationale, the database decisions, and the task
history are in [`docs/`](docs); this file is what you need to get it building and running.

## Prerequisites

| Tool | Version | Notes |
|---|---|---|
| Flutter | 3.47.5 (stable) | `flutter --version` must match exactly |
| Dart | 3.13.4 | Ships with the Flutter above |
| JDK | 23.0.2 | `C:/Program Files/Java/jdk-23.0.2` |
| Android SDK | compileSdk 36, minSdk 24, targetSdk 36 | |
| Android Gradle Plugin | 9.1.0 | Requires Gradle 9.x |
| Gradle | 9.3.1 | Via the wrapper; do not install separately |
| Emulator | `Pixel_3a_XL_API_35` | 1080x2160 at 400 dpi = 432x864 dp |

Point Flutter at the JDK explicitly:

```bash
flutter config --jdk-dir "C:/Program Files/Java/jdk-23.0.2"
```

Do not point it at Android Studio's bundled JBR. The 2026.1.4 install left
`C:/Program Files/Android/Android Studio/` holding only a partial `jbr/`; the complete copy sits at
the temporary path `Android Studio1/jbr` and is renamed out from under the config.

## The three commands that gate every change

```bash
dart format --line-length 90 .   # formatting is not automatic
flutter analyze                  # must report zero issues
flutter test                     # must be green
```

Run them in that order. `flutter analyze` catches the mistakes that matter most here — the layer
rules in [`AGENTS.md`](AGENTS.md) are enforced by nothing but the analyzer and review.

## Layout

```
lib/design/        tokens: colours, text styles, spacing, theme. No feature code.
lib/core/db/       AppDatabase, seed data, database providers
lib/core/utils/    currency and date formatting, app version
lib/features/<f>/  one folder per feature, each split domain/ data/ presentation/
lib/widgets/       shared components. Must not import anything from features/
test/              mirrors lib/. support/ holds shared test setup.
docs/              PRD, DESIGN, DATABASE, ARCHITECTURE, LAPORAN, and tasks/T00..T27
```

`domain/` is pure Dart — no `package:flutter`, no `package:sqflite`. That is what makes the
business rules unit-testable without a widget tree or a database. `data/` implements the
interfaces `domain/` declares. `presentation/` holds the Riverpod providers and the screens.

## Running it

```bash
flutter pub get
flutter devices                 # is an Android device listed?

flutter emulators --launch Pixel_3a_XL_API_35   # if not
flutter run
```

First launch asks you to create a PIN. The database seeds 4 categories and 12 sample transactions
so the screens are not empty; the sample rows are flagged with a "Data contoh" chip and should be
deleted before real use — see the Limitations section of [`docs/LAPORAN.md`](docs/LAPORAN.md).

## Building

```bash
flutter build apk --debug        # build/app/outputs/flutter-apk/app-debug.apk
```

Debug builds are ~190 MB because they carry every ABI. That is expected, not a packaging bug.

## Machine-specific settings

Three things in `android/` will break a build if they are "cleaned up". They are deliberate.

- **`ndkVersion = "28.0.13004108"`** is pinned in `android/app/build.gradle.kts`. Flutter's
  `flutter.ndkVersion` resolves to 28.2.13676358, which the local `android sdk list` does not
  offer, so AGP cannot provision it and configuration fails outright. The build prints a warning
  that two plugins ask for 28.2; it is only a warning, and the build completes.
- **`kotlin.incremental=false`** in `android/gradle.properties`. The pub cache is on `C:` and this
  project is on `D:`; Kotlin's incremental compiler stores relative paths and dies with "this and
  base files have different roots".
- **`path_provider` is deliberately not a dependency.** Nothing used it, and it dragged in
  `path_provider_android` → `jni` → a CMake native build, which is what made an NDK necessary at
  all. Adding it back re-introduces all three problems above.

## Tests

```bash
flutter test                                        # 175 tests
flutter test test/data/                             # sqflite_common_ffi, real SQL
flutter test test/widget/create_transaction_flow_test.dart   # one end-to-end flow
```

`test/support/in_memory_db.dart` is the shared FFI setup. Widget tests use
`databaseFactoryFfiNoIsolate` inside `tester.runAsync` — the isolate-backed factory deadlocks the
fake clock that `pump` drives.

## Known limitation

There is no PIN recovery. A forgotten PIN means clearing app data and losing the entire history.
The other two limitations are in [`docs/LAPORAN.md`](docs/LAPORAN.md) §5.2.
