# FRONTEND.md — Receipt Scan in the Caqu Flutter app

Lives in **this repository**. Tasks `R00`–`R08`, executed one at a time by an AI coding agent under the
protocol in `AGENTS.md` §3. Build to `API.md`. Read sections 0–3 before writing code.

---

## 0. What the user sees

1. On "Tambah Transaksi", expense mode, a **"Scan Struk"** action.
2. Offline, or in a build with no API URL, the action is disabled with the hint "Butuh koneksi internet".
3. First use only: a consent dialog explaining the photo is sent to an external AI service.
4. A source choice: **Ambil Foto** (camera) or **Pilih dari Galeri** (exactly one existing photo), then a
   progress state while the photo is processed.
5. The form is prefilled with what was found and a notice asks the user to check it.
6. Failure at any step ends in the normal form, still usable by hand.

The scan never saves anything. The user always taps "Simpan".

## 1. Rules inherited from `AGENTS.md`

| Rule | Consequence here |
|---|---|
| Layers: `domain/` is pure Dart, no `package:flutter` or `package:sqflite`; `data/` implements `domain/` | New `features/receipt/{domain,data,presentation}` follows the same split |
| Riverpod 3, hand-written providers, no codegen, `ref.mounted` after every `await`, `retry: (count, error) => null` for providers that fail normally | The scan controller fails normally, so it disables retry |
| No comments in code | None in the new files |
| No new dependency for what the standard library solves | Each new package is justified in `R01` |
| Money is `int` rupiah; dates are epoch ms | Total stays an integer; see the date note below |
| Do not add a table, column, or index without `DATABASE.md` first | Nothing in the schema changes |
| Add a token to `DESIGN.md` before using it | `R00` adds the scan UI spec before `R05` uses it |
| Validate at trust boundaries, including every value coming back from outside | The API response is validated again on the device |

**Date note.** `AGENTS.md` §6 says dates are UTC epoch milliseconds, but `DATABASE.md` §3 and the code
(`dayStart`, `TransactionDraft`) use **local calendar midnight**. Follow `DATABASE.md`. The API sends
`YYYY-MM-DD`; the app builds `DateTime(year, month, day)` in local time.

## 2. Existing code this feature plugs into

| Existing | Use |
|---|---|
| `TransactionDraft` (`transaction/domain/transaction_draft.dart`) | The scan result is mapped into a draft; `validate()` and `parseNominal()` already enforce the form rules |
| `TransactionFormScreen` (`transaction/presentation/`) | Hosts the scan action and applies the result to its controllers |
| `formatRupiahDigits`, `dayStart` (`core/utils/`) | Format the amount, normalise the date |
| `Category` and `categoryListProvider` (`category/`) | Source of the names sent as `categories[]` and the lookup for the suggestion |
| `sharedPreferencesProvider` (`auth/presentation/auth_providers.dart`) | Storage for the device token and the consent flag |
| `ConfirmDialog`, `EmptyState`, `ErrorState`, `LoadingState` (`widgets/`) | Reused for dialogs and states |
| `test/support/test_app.dart`, `in_memory_db.dart` | Widget and data test harness |

## 3. Target structure

```
lib/features/receipt/
  domain/
    scanned_receipt.dart            value type: merchant, date, total, categorySuggestion,
                                    items, subtotal, tax, discount
    scan_failure.dart               sealed: offline, timeout, notAReceipt, rateLimited,
                                    unauthorized, imageTooLarge, unsupportedFormat, invalid, server
    receipt_scan_repository.dart    interface: scan(bytes, mimeType, categories)
    scan_settings_repository.dart   interface: token get/set/clear, consent get/set
    scan_draft_mapper.dart          pure function: ScannedReceipt + categories -> TransactionDraft
    image_format.dart               pure function: bytes -> 'image/jpeg' | 'image/png' | 'image/webp' | null
  data/
    api_config.dart                 const baseUrl from --dart-define
    receipt_scan_repository_http.dart
    scan_settings_repository_shared_prefs.dart
  presentation/
    receipt_providers.dart
    scan_consent_dialog.dart
    scan_source_sheet.dart
```

`domain/` takes `Uint8List` and a MIME string, never `File`, so it stays free of Flutter and `dart:io`.

## 4. Behaviour rules

**Availability.** The action is enabled only when the API URL is configured **and** the device reports
a connection. A connection report is not proof of internet, so a failed request is handled as a normal
outcome, never a crash.

**Applying a result to the form.**

| Form field | Rule |
|---|---|
| `judul` | Set from `merchant` only if the field is empty |
| `nominal` | Set from `total` only if the field is empty, formatted with `formatRupiahDigits` |
| `kategori` | Set from the suggestion only if no category is chosen yet |
| `tanggal` | Set when the scan returned a valid date. The form's default date is not a user choice |
| `dompet` | **Never set.** `DESIGN.md` §5.6 says the wallet is never pre-filled |
| `tipe` | Unchanged. The action only exists in expense mode |

**Receipt breakdown.** A scanned `tax` becomes an editable fee row (`Pajak`) on the items page
when the printed prices do not already include it: a name and a price but no quantity, because the
scan returns it as one lump sum. The row is skipped when the read items already sum to `total` (a
receipt with a single tax-inclusive total), so the tax is never counted twice. It is stored as a
`transaksi_item` with `is_fee` set, so the form hides the quantity field and the detail screen
drops the `×`. A scanned `discount` stays a read-only `Diskon` line under the sum, since an item
price is always positive and cannot carry a deduction. `subtotal` is not used on the device. The
page closes with a `Total` row (row sum minus discount), and `nominal` starts equal to the scan's
`total`; saving the items page writes the row sum minus discount, so editing rows never drops the
non-item part of the receipt.

**Settings.** The device token and the consent flag live in `shared_preferences` under the keys
`scan_device_token` and `scan_consent_v1`. "Hapus Semua Data" does **not** touch them: they are not
financial data. Bumping the consent key (`_v2`) is how a future wording change re-asks.

**Image.** Two sources, both through the platform picker and both returning one photo:

- Camera: `pickImage(source: ImageSource.camera)`.
- Gallery: `pickImage(source: ImageSource.gallery)`. **Never `pickMultiImage`**: the user picks exactly one
  photo, and a single call enforces it.

Both use `maxWidth` and `maxHeight` of 1600 and `imageQuality` of 80, with no separate compression package.
A large PNG from the gallery may still exceed 4 MB; the server answers 413 and the app shows the size message.

- **Cancelling the picker** (a `null` result) ends the flow silently: no message, no network call, form untouched.
- **Format check before upload.** The app reads the first bytes of the file (`image_format.dart`), never the
  file name or the declared type, and accepts only JPEG, PNG, and WebP, the formats `API.md` allows. Anything
  else, for example a HEIC or HEIF photo from a phone gallery, stops before upload with the
  `unsupportedFormat` message. It must not reach the network.
- **Gallery photos are not always receipts.** The server's `not_a_receipt` answer is the normal outcome for a
  wrong pick; show its message and let the user choose again.
- **EXIF.** A photo can carry GPS coordinates and the device model. Receipts are sent to an external service,
  so `R08` checks whether the resized file still contains EXIF location data. If it does, stop and ask before
  adding any package to strip it (`AGENTS.md`: no new dependency without a reason).

**Permissions.** The system camera app and the photo picker are used, so **no `CAMERA` permission is
declared**. Verify this on a device in `R08`.

**Configuration.** `const apiBaseUrl = String.fromEnvironment('CAQU_API_BASE_URL')`. Empty means the
feature is off and the build behaves exactly like v1. No key or secret is ever compiled into the app.

## 5. Copy (Bahasa Indonesia)

| Situation | Text |
|---|---|
| Action label | `Scan Struk` |
| Disabled hint | `Butuh koneksi internet` |
| Consent title | `Kirim foto struk?` |
| Consent body (final wording only after the provider's terms are read) | `Foto struk dikirim ke layanan AI untuk dibaca dan tidak disimpan oleh Caqu. Data transaksi lain tetap ada di perangkatmu.` |
| Consent actions | `Batal` / `Lanjutkan` |
| Source sheet | `Ambil Foto` / `Pilih dari Galeri` |
| Progress | `Membaca struk...` |
| Success | `Periksa hasil scan sebelum menyimpan.` |
| Partial result | `Sebagian data tidak terbaca. Lengkapi sendiri.` |
| `offline` | `Butuh koneksi internet untuk scan struk.` |
| `timeout` | `Pemrosesan terlalu lama. Coba lagi atau isi manual.` |
| `notAReceipt` | `Foto tidak terbaca sebagai struk. Coba foto yang lebih jelas.` |
| `rateLimited` | `Batas scan tercapai. Coba lagi nanti atau isi manual.` |
| `imageTooLarge` | `Foto terlalu besar. Pilih foto lain.` |
| `unsupportedFormat` (checked on the device, before upload) | `Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.` |
| `server`, `invalid`, `unauthorized` (after retry) | `Gagal memproses struk. Isi manual atau coba lagi.` |

No message may contain a status code, a URL, a token, or a stack trace.

---

## 6. Tasks

Gate for every task: `dart format --line-length 90 .` then `flutter analyze` clean. Tasks that touch
tests also need `flutter test` green. Tick the box in the Progress section and stop.

### R00 — Amend the project docs (documents only, no code)

**Depends on:** owner decisions in `README.md` §8.

Update, in this order:

1. `AGENTS.md` §1: replace "No backend, no network calls at runtime" with: offline by default; the only
   sanctioned network use is the optional receipt scan, off in builds without `CAQU_API_BASE_URL`.
2. `AGENTS.md` §9: replace "Cloud sync, auth, backend" with "Cloud sync and auth". Add a line stating
   that the receipt scan is in scope and points to `docs/features/receipt-scan/`.
3. `PRD.md`: add user story **US-12 Scan a receipt** with acceptance criteria drawn from sections 0, 4
   and 5 of this file.
4. `DESIGN.md` §5.6: add the "Scan Struk" action, its disabled state, the progress state, and the two
   dialogs. Use only existing tokens; add a token first if one is truly missing.
5. `DATABASE.md`: add one line stating that this feature changes no table, column, or index.

**Done when**

- [ ] `AGENTS.md` no longer forbids the scan and still forbids everything else it forbade
- [ ] US-12 exists in `PRD.md` with testable criteria
- [ ] `DESIGN.md` specifies every new UI state used by `R05` and `R06`
- [ ] `LAPORAN.md` is untouched

### R01 — Dependencies and Android configuration

**Depends on:** R00. **Gate adds:** `flutter build apk --debug`.

Add to `pubspec.yaml`, each with a reason recorded in the task report:

| Package | Why the standard library is not enough |
|---|---|
| `http` | Multipart upload, timeouts, and a `MockClient` for tests; `dart:io` `HttpClient` makes multipart hand-built and error-prone |
| `image_picker` | Camera and gallery access, with built-in resize and quality |
| `connectivity_plus` | A live connectivity stream so the button reacts without polling |

Then:

- Add `<uses-permission android:name="android.permission.INTERNET"/>` to
  `android/app/src/main/AndroidManifest.xml` (the **main** manifest).
- Do **not** declare `CAMERA`.
- Run `flutter pub get`, then `flutter pub deps` and check that `path_provider` and `jni` did **not**
  enter the tree. `AGENTS.md` §1 records that they pull in a CMake native build and break the NDK setup
  on this machine. **If either appears, stop and report instead of continuing.**

**Done when**

- [ ] The three packages are in `pubspec.yaml` and `pubspec.lock`
- [ ] The main manifest declares `INTERNET`; `CAMERA` is not declared
- [ ] `flutter pub deps` shows neither `path_provider` nor `jni`
- [ ] `flutter build apk --debug` succeeds
- [ ] `flutter analyze` clean

### R02 — Domain: models, failures, interfaces, mapper

**Depends on:** R01. Pure Dart, no Flutter imports.

Create `scanned_receipt.dart`, `scan_failure.dart`, `receipt_scan_repository.dart`,
`scan_settings_repository.dart`, and `scan_draft_mapper.dart`.

`scan_draft_mapper.dart` exposes one pure function that turns a `ScannedReceipt` and the user's
`Category` list into a `TransactionDraft`:

- `judul` from `merchant` or `''`; `nominal` from `total` as a plain digit string or `''`.
- `tipe` is `expense`; `dompetId` is null; `catatan` is null.
- `kategoriId` from a case-insensitive name match, else null.
- `tanggal` from `date` as local midnight, null if it is after today.

Also create `image_format.dart`: a pure function that inspects the first bytes and returns `image/jpeg`
(`FF D8 FF`), `image/png` (`89 50 4E 47`), `image/webp` (`RIFF` at 0 and `WEBP` at 8), or null. It never
reads a file name.

**Done when**

- [ ] `test/image_format_test.dart` covers JPEG, PNG, WebP, a HEIC header, a GIF header, an empty list, a list
  shorter than the header, and a `.jpg` name on non-image bytes
- [ ] `test/receipt_draft_mapper_test.dart` covers: full result, every field null, unknown category,
  case-insensitive category match, future date nulled, a `total` of zero or negative treated as missing
- [ ] No file in `domain/` imports `package:flutter` or `dart:io`
- [ ] `flutter analyze` clean, `flutter test` green

### R03 — Data: HTTP repository and settings

**Depends on:** R02.

- `api_config.dart` with the `String.fromEnvironment` constant.
- `receipt_scan_repository_http.dart`: registers a device when no token is stored; sends the multipart
  request with `categories[]`; 45 s timeout; maps every `API.md` §5 code to a `ScanFailure`; on `401`
  clears the token, registers once, and retries once; validates the response per `API.md` §6.
- `scan_settings_repository_shared_prefs.dart` for the token and the consent flag.

**Done when**

- [ ] `test/data/receipt_scan_repository_test.dart` (with `MockClient`) covers: success, partial result
  with nulls, each error code, a `401` then success after re-register, a second `401`, an invalid body,
  a timeout, and a response with a negative `total`
- [ ] `test/data/scan_settings_repository_test.dart` covers token and consent round trips
- [ ] The token never appears in a thrown message or a log
- [ ] `flutter analyze` clean, `flutter test` green

### R04 — Providers

**Depends on:** R03.

In `receipt_providers.dart`: repository providers, a connectivity provider, a `scanAvailableProvider`
(`configured && online`), and an `AsyncNotifier` scan controller that holds the last result or failure.

**Done when**

- [ ] The controller sets `retry: (count, error) => null`
- [ ] `ref.mounted` is checked after every `await`
- [ ] `scanAvailableProvider` is false when the URL is empty or the device is offline
- [ ] `flutter analyze` clean, `flutter test` green

### R05 — UI: the scan action and the apply rules

**Depends on:** R04, R06.

In `TransactionFormScreen`:

- Show "Scan Struk" in create mode and expense type only; hidden when editing or on income.
- Disabled, with the hint, when `scanAvailableProvider` is false.
- Flow: consent (first time) -> source sheet -> progress -> apply the result per section 4 -> notice.
- Failures show the section 5 copy and leave the form untouched and usable.
- Apply rules exactly as the table in section 4.

**Done when**

- [ ] Nothing is saved by the scan; only form fields change
- [ ] The wallet is never set
- [ ] Fields the user already filled are not overwritten (except the date, per the rule)
- [ ] A partial result shows the partial notice; a full result shows the success notice
- [ ] The form looks unchanged when the feature is unavailable, other than the disabled action
- [ ] `flutter analyze` clean, `flutter test` green

### R06 — Consent dialog and source sheet

**Depends on:** R04.

`scan_consent_dialog.dart` and `scan_source_sheet.dart` using `DESIGN.md` tokens. The sheet has exactly two
options, **Ambil Foto** and **Pilih dari Galeri**; the gallery option picks one photo only. The consent result is
stored under `scan_consent_v1`, and the dialog is shown only until it has been accepted once.
Declining stores nothing and starts nothing. Add one line about the optional scan to the "Tentang Caqu"
sheet.

**Done when**

- [ ] Decline cancels the whole flow with no network call
- [ ] Closing the sheet or cancelling either picker ends the flow with no message and no network call
- [ ] The gallery option cannot select more than one photo
- [ ] Accept is remembered; the next scan skips the dialog
- [ ] Contrast meets WCAG AA as `AGENTS.md` §7 requires
- [ ] `flutter analyze` clean

### R07 — Tests

**Depends on:** R05, R06.

Widget tests in `test/widget/receipt_scan_flow_test.dart`, with a fake `ReceiptScanRepository`:

- Action disabled offline and with no API URL; the rest of the form still works.
- Success prefills judul, nominal, kategori, tanggal and never the wallet.
- Existing input is not overwritten.
- Each failure shows its message and leaves the form usable.
- Consent appears once, decline makes no call, accept proceeds.
- Camera and gallery sources both reach the repository with the picked bytes; a cancelled picker makes no call.
- A HEIC-like file from the gallery shows the `unsupportedFormat` message and makes no network call.
- A `not_a_receipt` answer to a gallery pick shows its message and leaves the form usable.
- A scan result followed by "Simpan" writes a normal `transaksi` row through the existing path.

**Done when**

- [ ] All of the above pass; no real network access in any test
- [ ] `flutter analyze` clean, `flutter test` green

### R08 — Device verification and docs

**Depends on:** R07, backend `B10`.

On the emulator against the deployed API:

- Scan a real receipt online, then correct a field and save.
- Switch on airplane mode: the action disables and the hint shows. Switch it off: it enables again.
- Trigger each failure that can be provoked (offline mid-request, a non-receipt photo, a huge PNG).
- Pick from the gallery: a JPEG receipt, a PNG, a screenshot of a digital receipt, and a HEIC or HEIF photo if
  the device camera can save one. Confirm the unsupported one stops on the device.
- Check whether a resized gallery or camera photo still carries EXIF GPS data (see section 4).
- Confirm no `CAMERA` permission prompt appears and the picker works.
- Confirm a build without `CAQU_API_BASE_URL` has no scan behaviour and matches v1.
- Capture screenshots into `docs/screenshots/` and list them in `DESIGN.md` §7.
- Update `LAPORAN.md` §1.1: all data stays on the device, and the network is used only for the optional
  scan. **Do this only now, when the feature actually ships.**

**Done when**

- [ ] Every scenario above is observed and recorded with its outcome
- [ ] Screenshots are saved and listed
- [ ] `LAPORAN.md` is updated to match reality
- [ ] `flutter analyze` clean, `flutter test` green, `flutter build apk --debug` succeeds

---

## 7. Agent rules

- Stay inside this file's scope. If a task seems to need a schema change, a new package, or a new token,
  stop and ask.
- Money is an `int`. No `double` anywhere in this feature.
- Never log or display the token, the API URL, or a status code to the user.
- The API response is untrusted. Validate before it reaches a draft.
- The scan never saves, never sets the wallet, and never runs without consent.
- One task per session. Tick the box below and stop.

### Progress

- [x] R00 Amend the project docs
- [x] R01 Dependencies and Android configuration
- [x] R02 Domain: models, failures, interfaces, mapper
- [x] R03 Data: HTTP repository and settings
- [x] R04 Providers
- [x] R05 UI: the scan action and the apply rules
- [x] R06 Consent dialog and source sheet
- [x] R07 Tests
- [ ] R08 Device verification and docs
