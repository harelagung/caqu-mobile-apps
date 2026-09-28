# DESIGN.md — Caqu

> App: **Caqu** (Catatan Saku) — offline personal expense tracker for Android.
> Base: Material 3, heavily overridden. No `ColorScheme.fromSeed` for the app palette — the
> canvas colours below are not a Material colour scheme, and forcing them through one breaks the
> peach/dark split.
>
> **Provenance.** The reference for this system is a single design brief plus a screenshot the
> agent could not view (no image input capability). Colour values and layout composition were
> derived by analysing the screenshot's raw pixel data — median-cut clustering for the palette,
> a coarse 56×30 luminance grid for composition. What that yields is reliable for colour and
> gross layout. It is **not** reliable for icon shapes, control sizes, or font metrics. Every
> `[DERIVED]` value below is an engineering estimate, not an observation. Confirm against a real
> device before treating it as pixel-accurate.
>
> Tags: `[DERIVED]` from the reference · `[DECISION]` product choice, not from the reference ·
> `[FIX]` a deliberate deviation from the brief to meet WCAG AA.

---

## 0. Product decisions

| Question | Decision |
|---|---|
| Home grid (4 tiles) | Pengeluaran · Pemasukan · Dompet · Laporan |
| Scope tier | CRUD only. Budget, export, notifications, legal, and search history are cut — see §6. |
| White search bar on Home | Searches transactions, not location. |
| Multi-wallet | v1 is one seeded wallet. `DompetScreen` is a `ListView` so more rows are additive, not a restructure. |
| Row tap on a transaction | Opens a read-only detail screen with Edit and Delete. Not inline edit, not a no-op. |
| Default Riwayat period | Bulan Ini. |

**The 4 Home tiles are not passive navigation.** Pengeluaran and Pemasukan open the transaction
form with the type already set; Dompet and Laporan open their screens. This is a `[DECISION]` that
replaces a plain "browse" grid.

---

## 1. Design concept: Split Canvas

Two background modes, never mixed on one screen. **Every new screen must declare which mode it
uses before it is built.**

| Mode | Screens | Structure |
|---|---|---|
| **A — Solid Peach Canvas** | Home | The whole background is peach. Content floats directly on it. No dark sheet. |
| **B — Header + Dark Sheet** | Riwayat, Dompet, Laporan, Profile | Top 18–22% is peach (status bar, page title, optional profile row). Below it one large dark container with 32 px rounded top corners holds all content. |
| **C — Full screen** | Lock, Create PIN, transaction form, category form, detail | Neither canvas. Full-bleed, one background, chosen to suit the task. |

Pinch the two modes together and the app stops looking designed. Commit to one per screen.

---

## 2. Tokens

### 2.1 Colour

#### Mode A — peach canvas

```dart
const peachBackground      = Color(0xFFF3A968);
const peachGradientTop     = Color(0xFFF7BE87);
const peachGradientBottom  = Color(0xFFEF9A56);
const searchBarSurface     = Color(0xFFFFFFFF);
const textOnPeachPrimary   = Color(0xFF1A1A1A);
const textOnPeachSecondary = Color(0xFF3D3D3D);
const navInactiveOnPeach   = Color(0xFF6B4A2E);  // avatar ring only — see 2.1
```

#### Mode B — dark sheet

```dart
const darkSheet            = Color(0xFF161616);
const darkSheetElevated    = Color(0xFF1F1F1F);
const hairline             = Color(0xFF3A3A3A);
const textOnDarkPrimary    = Color(0xFFFFFFFF);
const textOnDarkSecondary  = Color(0xFF9C9C9C);
const navActiveOnDark      = Color(0xFFFFFFFF);
const navInactiveOnDark    = Color(0xFF6E6E6E);
const homeIndicatorBar     = Color(0xFFFFFFFF);
```

#### Semantic — amount colours

The same semantic role needs a different value per canvas. Using the dark-sheet value on peach
is what the brief originally specified and it fails badly: `expenseNegative` on peach is
**1.54:1**, effectively unreadable.

```dart
// on dark sheet
const incomePositive   = Color(0xFF3DD16A);   //  9.07:1
const expenseNegative  = Color(0xFFFF5C5C);   //  5.98:1
const neutralAmount    = Color(0xFFFFFFFF);

// on peach
const incomeOnPeach    = Color(0xFF0A4325);   //  5.80:1  [FIX] replaces incomePositive
const expenseOnPeach   = Color(0xFF632C1D);   //  5.60:1  [FIX] replaces expenseNegative
```

`errorOnDark` reuses `expenseNegative`. Validation messages appear on both canvases, so the
form screens (Mode C) need a value that works on the light form background — use
`expenseOnPeach` there.

#### Contrast audit

Measured, not assumed. WCAG AA needs 4.5:1 for body text and 3:1 for large text and UI icons.

| Token pair | Ratio | Verdict |
|---|---|---|
| `textOnPeachPrimary` on `peachBackground` | 8.86 | AA body |
| `textOnPeachSecondary` on `peachBackground` | 5.53 | AA body |
| `navInactiveOnPeach` on `peachGradientBottom` | 3.57 | AA icon, the binding end |
| `navInactiveOnPeach` on `peachGradientTop` | 4.79 | AA icon |
| `navInactiveOnPeach` on `peachBackground` | 3.87 | AA icon |
| `incomeOnPeach` on `peachBackground` | 5.80 | AA body |
| `expenseOnPeach` on `peachBackground` | 5.60 | AA body |
| `textOnDarkPrimary` on `darkSheet` | 18.10 | AAA |
| `textOnDarkSecondary` on `darkSheet` | 6.59 | AA body |
| `navInactiveOnDark` on `darkSheet` | 3.55 | AA icon |
| `incomePositive` on `darkSheet` | 9.07 | AAA |
| `expenseNegative` on `darkSheet` | 5.98 | AA body |
| `incomePositive` on `darkSheetElevated` | 8.26 | AAA |
| `expenseNegative` on `darkSheetElevated` | 5.45 | AA body |
| `navInactiveOnPeach` as briefed (`#8A6A4F`) | **2.51** | **FAILS** — replaced |
| `navInactiveOnPeach` on `peachBackground` only (`#7A5637`) | **2.93 on `peachGradientBottom`** | **FAILS** — the peach header is a gradient, not the flat colour, and its lightest end is the binding one. Replaced with `#6B4A2E`. Verify every peach token against the gradient, not `#F3A968`. |
| `navActiveOnPeach` on `darkSheet` (Home) | **1.04** | **FAILS** — the bottom nav is painted by the shell below the IndexedStack, so its backdrop is `darkSheet` on all five screens including Home, where peach is only the header. The bar takes the dark pair unconditionally; see §5.3. |
| `expenseNegative` on `peachBackground` | **1.54** | **FAILS** — replaced |
| `searchBarSurface` on `peachBackground` | **1.97** | fails 3:1 — accepted, see below |

**Accepted exception: the white search bar.** 1.97:1 against peach, below the 3:1 that WCAG 1.4.11
asks for on a non-text boundary. It is kept white because it is the single most recognisable
element in the reference and a filled control with text inside it is a weaker case than a bare
input border. Add `Border.all(color: Color(0x1A000000))` — 10% black — to give the bar a visible
edge. Do not darken the bar; that changes what the reference shows.

**`hairline` at 1.59:1** is intentional and is not a contrast failure — WCAG non-text contrast
exempts pure dividers that are not the only thing conveying grouping. Every divider in this app
sits between two items that are also separated by spacing.

### 2.2 Typography

`Sora`, bundled in `assets/fonts/`. `[DERIVED]` — the brief suggested a geometric sans via
`google_fonts`, but that package downloads at runtime, which contradicts the app being offline.
Bundle the `.ttf` files and set `fontFamily` in `pubspec.yaml` instead.

| Style token | Size | Weight | Used for |
|---|---|---|---|
| `displayHeading` | 26 | 700 | "Riwayat", greeting, detail screen amount |
| `titleLarge` | 18 | 600 | Home tile labels, page titles |
| `titleMedium` | 16 | 600 | Menu row labels, category name in form |
| `bodyLarge` | 15 | 500 | Transaction title, search result title |
| `bodyMedium` | 14 | 400 | Category and date subtext, field labels |
| `bodySmall` | 12 | 400 | Timestamps, helper text, status |
| `amountLarge` | 20 | 700 | Summary card totals, detail screen amount |
| `amountMedium` | 15 | 700 | Amount in a list row, `amountMedium` is 700 not 500 so it holds up against `bodyLarge` next to it |
| `caption` | 11 | 400 | App version, disclaimers, "Tanpa Kategori" |

Weight 700 for amounts is not decorative. Rupiah figures with many digits read as noise at 400.

### 2.3 Spacing, radius, elevation

```dart
const spacingXs  = 4.0;
const spacingSm  = 8.0;
const spacingMd  = 16.0;
const spacingLg  = 20.0;
const spacingXl  = 24.0;
const spacingXxl = 32.0;

const radiusTile        = 20.0;  // Home tiles
const radiusSearchBar   = 30.0;  // search pill — full-round on a 56 dp bar
const radiusSheetTop    = 32.0;  // dark sheet top corners
const radiusCard        = 16.0;  // summary card, list rows, forms
const radiusPill        = 999.0; // badges, chips, avatar
```

Horizontal screen padding is `spacingLg` (20) on every screen, without exception. Nothing
overrides it.

**Elevation: none.** No shadow anywhere. Separation comes from colour contrast and spacing only.
This is the brief's most load-bearing rule — it is what makes the peach and dark surfaces read
as flat planes rather than stacked cards.

### 2.4 Grid and layout

- Home tile grid: 2 columns × 2 rows, `spacingMd` gutter, aspect ratio 1:0.85.
- Bottom nav: 3 icon-only slots, evenly spaced, 56 dp bar plus a 5 dp home indicator pill.
- Minimum touch target 48 dp, including the Home tiles and every swipe action.
- List rows are 64 dp minimum so the amount column has room at `amountMedium`.

---

## 3. Category colour and icon

### 3.1 The pattern changed, and here is why

The brief specified a solid category-coloured tile with a white icon. Measured, that fails for
six of eight categories:

| Category as briefed | White icon on that colour | Verdict |
|---|---|---|
| Makanan `#F5A65B` | 2.00 | fails |
| Tagihan `#E8B04B` | 1.95 | fails |
| Kesehatan `#5BC8B0` | 2.03 | fails |
| Lainnya `#9C9C9C` | 2.75 | fails |
| Belanja `#E5776B` | 2.92 | fails |
| Transport `#5B9BD5` | 2.96 | fails |
| Pendidikan `#6C8EEF` | 3.11 | marginal |
| Hiburan `#A77BD1` | 3.28 | passes |

**Adopted pattern:** the icon takes the category colour, and the tile background is that same
colour at 18% opacity over `darkSheetElevated`. All eight then clear 4.0:1.

```dart
const categoryMakanan    = Color(0xFFEAAF7B);
const categoryBelanja    = Color(0xFFE07871);
const categoryTransport  = Color(0xFF58BAE4);
const categoryHiburan    = Color(0xFFC985E0);
const categoryTagihan    = Color(0xFFEAD653);
const categoryKesehatan  = Color(0xFF62DAC2);
const categoryPendidikan = Color(0xFF9586DF);
const categoryLainnya    = Color(0xFF9B9B9B);
```

Icon colour against its own 18% tile: 5.84, 4.23, 5.31, 4.59, 7.10, 6.43, 4.04, 4.39 — all pass
AA body, not merely AA non-text.

**Two pairs remain perceptually close:** Transport↔Kesehatan (RGB distance 48) and
Hiburan↔Pendidikan (52). This is acceptable and deliberately not "fixed" by nudging hues,
because colour is never the sole identifier here: every category also has a distinct icon and
its name is always rendered as text. WCAG 1.4.1 is satisfied by the combination. If a future
category is added, check the distance against all eight and accept below 55 only for the same
reason.

### 3.2 Icon set

Forty curated Material icons live in `CategoryStyle` (`lib/design/category_style.dart`). No
runtime icon browser, no search dialog. The picker is a fixed grid — eight of the forty will be
used by the seed and the rest exist so a user's own categories do not all look alike.

Pick icons that are silhouettes at 20 dp. Avoid anything with interior detail; it turns to mush
in a 40 dp tile.

---

## 4. Components

| Component | File | Notes |
|---|---|---|
| `DarkSheet` | `lib/widgets/dark_sheet.dart` | `ClipRRect` with `radiusSheetTop` on the top corners only, `darkSheet` background, fills below the peach header. Takes the header height as a parameter rather than measuring it. |
| `CategoryTile` | `lib/widgets/category_tile.dart` | Home grid. `darkSheetElevated` background, icon tinted with the tile's semantic colour, label bottom-left at `titleLarge` in `textOnDarkPrimary`. Receives colour as a parameter — it must not import `features/`. |
| `TransactionSearchBar` | `lib/widgets/transaction_search_bar.dart` | White pill, `radiusSearchBar`, 56 dp tall, leading search icon, placeholder "Cari transaksi...", trailing period chip. Owns a `TextEditingController` supplied by the caller. **Sets `filled: false` on its own `InputDecoration` and must keep doing so** — the app-wide theme fills every field with `darkSheetElevated`, and inheriting that paints over the white pill. See §7.3. |
| `RecentTransactionTile` | `lib/widgets/recent_transaction_tile.dart` | On peach, no card background. Clock icon, title at `bodyLarge`, subtext "Kategori • Rp 45.000" at `bodyMedium`. This is the three most recent transactions — **not** search history. |
| `MonthlySummaryCard` | `lib/widgets/monthly_summary_card.dart` | Inside the dark sheet. `darkSheetElevated` background, `radiusCard`. Period label, then total expense and total income side by side at `amountLarge`, then a net-change line. The brief called for decorative chart artwork behind the content; keep it at under 6% opacity or drop it. |
| `TransactionListItem` | `lib/widgets/transaction_list_item.dart` | Leading 40 dp rounded square using the §3.1 pattern. Title `bodyLarge`, subtext `bodySmall`, trailing amount `amountMedium` with `+`/`−` prefix in the semantic colour. Sized for a swipe target. |
| `ProfileHeader` | `lib/widgets/profile_header.dart` | Greeting, name, circular avatar top-right in the peach header, pencil beside it. Avatar is a colour chip with the first letter, not a photo. The chip carries a 2 dp `navInactiveOnPeach` ring: a light tint on the peach header measures 1.09:1 with no ring, which is not an edge. |
| `QuickActionCard` | `lib/widgets/quick_action_card.dart` | Overlaps the peach/dark seam via `Stack` plus `Transform.translate`. **Highest layout risk in the app — build and check this one on a device first.** |
| `SettingsMenuTile` | `lib/widgets/settings_menu_tile.dart` | Icon, label, optional chevron, optional leading dot. 56 dp. |
| `AppBottomNavBar` | `lib/widgets/app_bottom_nav_bar.dart` | Three icon slots plus the home indicator. Takes the active index and an `onTap`. Takes explicit active/inactive colours as parameters — the bar is used on both canvases. |
| `SubRouteScaffold` | `lib/widgets/sub_route_scaffold.dart` | The bar and the home indicator for a screen pushed above `AppShell`. Holds `activeIndex: 0`, because a pushed screen is not a tab, and pops back to the shell on a tab tap so the shell keeps owning the tab state. |
| `PeriodChip` | `lib/widgets/period_chip.dart` | Pill with a label and a caret. Drives the period filter. |
| `FilterSheet` | `lib/features/transaction/presentation/filter_sheet.dart` | Category, type, and period. Returns a value; holds no state of its own beyond the open/close animation. |
| `SortSheet` | `lib/widgets/sort_sheet.dart` | Four options, single select. |
| `ConfirmDialog` | `lib/widgets/confirm_dialog.dart` | Title, body, cancel/destructive pair. The destructive action uses `expenseOnPeach` on light and `expenseNegative` on dark — pass the colour in, do not read the ambient theme. |
| `EmptyState` | `lib/widgets/empty_state.dart` | Icon, title, body, optional action. The body names the active filters when filters are on. |
| `ErrorState` | `lib/widgets/error_state.dart` | Message plus a retry button. |
| `LoadingState` | `lib/widgets/loading_state.dart` | Centred progress indicator on the current canvas colour. |

All three take a `canvas` argument, `StateCanvas.dark` by default. Home is the only screen on
peach; the dark default exists so the seven dark screens never pass it. The colour comes from the
argument and not from the ambient theme, the same rule `ConfirmDialog` follows — see §2.1. The
`accent` role flips with the canvas, because `peachBackground` on `peachBackground` is nothing at
all, and a filled action button on peach is near-black with peach text, not the reverse.

---

## 5. Screen specs

### 5.1 Lock (Mode C)

```
[darkSheet background]
  Caqu wordmark, peach
  "Masukkan PIN"
  4 dot indicators, filled as digits land
  numeric keypad, 3x4, custom not a TextField
  "Lupa PIN?" — hidden in v1, see PRD §10
```

Using a custom keypad rather than a `TextField` removes the soft keyboard, which on a lock
screen is both slow and reveals the input method. Dots shake on a wrong entry.

### 5.2 Create PIN (Mode C)

Same shell as Lock, with two states: enter, then confirm. One indicator row, an error line
underneath, and a back affordance that returns to the enter state with digits cleared.

### 5.3 Home (Mode A)

```
[peachBackground with a subtle vertical peachGradientTop → peachGradientBottom]
  SearchTransactionBar("Cari transaksi...", periodChip)
  Grid 2x2:
    CategoryTile(Pengeluaran)  CategoryTile(Pemasukan)
    CategoryTile(Dompet)       CategoryTile(Laporan)
  "Transaksi Terbaru" label, textOnPeachPrimary, titleMedium
  RecentTransactionTile x3
  --- Spacer() ---
  AppBottomNavBar(Home active, dark colours — the bar's backdrop is darkSheet, not the header)
  HomeIndicatorBar
```

All tile icons sit on `darkSheetElevated` tiles, so the dark accent carries through onto peach.

The bar is the one thing on this screen that is not on peach. `AppShell` owns it and paints it
below the IndexedStack, so its backdrop is `scaffoldBackgroundColor` — `darkSheet` on every tab,
Home included. The peach is a header here, not the bar's canvas. The block above predates that
split and still shows Search above Grid; the built order is Grid, Search, then the recent list.

If any seeded sample transaction is still present, show a "Data contoh" chip above the recent
list. See PRD §10.

### 5.4 Riwayat (Mode B)

```
[peach header: "Riwayat", search icon, filter icon, sort icon]
[darkSheet]
  PeriodChip ("Bulan Ini ▾")
  MonthlySummaryCard
  TransactionListItem, grouped by date with a bodySmall date heading
  FAB (add)
  AppBottomNavBar(Riwayat active, dark colours)
  HomeIndicatorBar
```

One filter state drives the period chip, the summary card, and the list. They cannot disagree.

### 5.5 Transaction detail (Mode C)

```
[light surface]
  back, title "Detail", delete icon
  40 dp category icon, tinted
  judul, amountLarge, semantic colour
  rows: Kategori, Tanggal, Dompet, Catatan
  filled button "Edit" full width
```

Read-only. Edit and Delete are the only actions.

### 5.6 Transaction form (Mode C)

```
[light surface]
  app bar: "Tambah Transaksi" / "Edit Transaksi", close
  amount field, amountLarge, numeric keyboard, centred
  type segmented control, disabled when editing
  title field
  category picker row → bottom sheet
  date row → date picker, max is today
  note field, 3 lines
  filled button "Simpan"
```

Amount is the largest thing on the screen because it is the field users look for.

The type control is two equal halves, not two segments sized to their labels. "Pengeluaran" and
"Pemasukan" need 381 dp at their natural size and the row has 353 dp on the narrowest phone this
ships on, so the split follows the available width instead of the words. The label is `bodySmall`
(12 sp) and may ellipsize; 14 sp does not fit twice across 353 dp at any padding that does not
look cramped. Found by T26 on the 393 dp test viewport.

### 5.7 Dompet (Mode B)

```
[peach header: "Dompet"]
[darkSheet]
  balance block: label "Saldo" at caption, value at amountLarge
  WalletRow, one seeded
  SubRouteScaffold(Dompet is not a tab — reached from Home, so the active slot stays Home)
```

### 5.8 Laporan (Mode B)

```
[peach header: "Laporan"]
[darkSheet]
  period label
  "Total Pengeluaran" + amountLarge
  per category, largest first:
    name              amount        share %
    [proportional bar, FractionallySizedBox]
  SubRouteScaffold(active = Home, since Laporan is reached from Home)
```

Bars are layout, not a chart. No plotting package. See `AGENTS.md` §9.

### 5.9 Profile (Mode B)

```
[peach header: ProfileHeader, profileHeaderHeight]
[darkSheet, QuickActionCards straddling the seam]
  QuickActionCard(Kategori) | QuickActionCard(Dompet) | QuickActionCard(Bantuan)
  SettingsMenuTile("Ganti PIN")
  SettingsMenuTile("Hapus Semua Data")
  SettingsMenuTile("Tentang Caqu")
  Spacer
  caption: app version
  AppBottomNavBar(Profile active)
```

The three cards are a `Stack` sibling of the `SheetScreen`, not children of the `DarkSheet`: the
sheet clips to its rounded corners, so a card placed inside it cannot cross the seam. They sit
`quickActionCardsAboveSeam` above the seam in a `quickActionRowHeight` band, and the dark sheet
body reserves the remainder of that band as its top padding. The body does not scroll, so nothing
can pass behind the cards.

`SheetScreen` pads its own title bar only, so the body owns its own horizontal inset. Below the
band everything shares one left rail at `screenPadding` — the menu rows and the version caption
align with the cards and the header greeting. `AppSpacing.xl` separates the band from the first
row; without it the cards sit flush on top of `Ganti PIN`.

With no name saved the header shows the greeting alone: no name line reserving heading height, no
avatar with a blank letter, and no invented placeholder. The pencil stays, because it is how a
name gets set.

The three `SettingsMenuTile` rows are rendered here but wired in T23. Until then they carry a
`Segera` label in the trailing slot instead of a chevron, since a chevron on a row that goes
nowhere is a promise the screen cannot keep.

### 5.10 Category list and form (Mode B / Mode C)

List: rows of tinted icon, name, transaction count, chevron. Plus FAB.
Form: name field, an 8-swatch colour row, a 40-icon grid, then save. The selected colour and
icon preview live at the top so the choice is visible while picking.

### 5.11 Profile actions (T23)

```
Ganti PIN        -> ChangePinScreen        (Mode C, PinScreenShell)
Hapus Semua Data -> AlertDialog            (dark canvas, destructive)
Tentang Caqu     -> bottom sheet           (darkSheetElevated)
```

`ChangePinScreen` is `PinScreenShell` in three stages, current then new then confirm, so it is
`CreatePinScreen` with the old PIN in front. No new token, and no new screen shell: the keypad, the
dots, and the fixed error line are the ones T10 already owns.

The reset confirmation is an `AlertDialog`, not a screen, and it is the one destructive action in
the app that asks for the PIN instead of a second tap. That is the whole point of it: it separates
a mis-tap from a lost history. Its body enumerates what goes in the words the user can check
against what they see, and it names the profile because the reset clears the name and the avatar
too. `confirmDialog` could not carry this, since it has no field to verify with.

"Tentang Caqu" is a bottom sheet beside "Bantuan" because both are reference text a user opens and
dismisses, not a place they stay. It reuses `IconTextRow` with `Bantuan`'s tips, so the two sheets
cannot drift apart.

### 5.12 Loading, empty, and error (T24)

Every list branches on `AsyncValue.when` and reads nothing through `.value`. A `.value` read with
a `??` fallback is the same bug wearing a hat: it renders a definite answer for a value that has
not arrived. The three shared widgets carry the states, and the per-screen notes are only what
the shared widgets do not already say.

| Screen | Loading | Empty | Error |
|---|---|---|---|
| Home recent | 3 row-height spinner slots | `EmptyState` peach, "Catat pengeluaran" | `ErrorState` peach, retry invalidates `recentTransactionsProvider` |
| Riwayat list | 5 row skeletons | `EmptyState` from `emptyListCopy` | `ErrorState`, retry invalidates `transactionListProvider` |
| Riwayat summary | 160 dp block | — | one quiet line, retry invalidates `monthlySummaryProvider` |
| Riwayat filter sheet | 3 pill skeletons | `Semua` chip alone | one line, retry invalidates `categoryListProvider` |
| Transaction form category | 14 dp spinner, no chevron | "Belum ada kategori" | "Gagal dimuat, ketuk untuk coba lagi" |
| Category picker sheet | — | sentence explaining where to make one | — |
| Dompet | balance + 2 row skeletons | `EmptyState`, no action | `ErrorState` + inline retry on the balance |
| Laporan | skeleton block | `EmptyState`, period-aware body | `ErrorState`, retry |
| Category list | `LoadingState` | `EmptyState`, "Tambah Kategori" | `ErrorState` |

Three rules the table above encodes:

- **A failed summary is not a failed screen.** The list under it has its own error state, so a
  full `ErrorState` would stack two. One line, one retry, no `SizedBox.shrink()`.
- **A field that cannot be tapped must not show a chevron.** A chevron promises an affordance
  the field is not currently able to deliver, so the loading state swaps it for a spinner.
- **A provider whose failure is a normal outcome sets `retry: (count, error) => null`.** Without
  it, Riverpod 3 retries a failing read forever. `databaseReadyProvider` is the deliberate
  exception: the database failing to open is not a normal outcome, and there is nothing to
  offer but a restart.

The one sentence the empty list shows is built by `emptyListCopy` in
`transaction_filter.dart`, in `domain/` so it is unit tested without a widget tree. It names the
active constraints and drops the period as soon as anything else is active, because the period
is already on the chip above. A filter pointing at a category that has since been deleted says
so rather than trailing off after "di ".

---

## 6. Cut from the brief

| Cut | Reason |
|---|---|
| Budget / Anggaran | Its own entity and CRUD set. Out of "CRUD sederhana" scope. |
| Export CSV / PDF | A dependency and a screen for little academic value. |
| Notifications | No scheduler in a local-only CRUD app. |
| Legal | Not a code artefact. Replaced by "Tentang Caqu". |
| Search history | Needs its own table for a feature that duplicates the recent list. Replaced by the three most recent transactions. |
| `transfer` type | Only `expense` and `income`. |
| Multi-wallet UI | One seeded row. |
| Chart library | Proportional bars only. |

## 7. Device verification (T27)

Checked on `emulator-5554` — API 35, 1080×2160 at 400 dpi, so 432×864 dp — against the built APK.
By reading rendered pixels, not by reading the source: two of the findings below are defects the
analyzer and the test suite could not see, and both were invisible until a screenshot was measured.

1. **Tokens confirmed.** `peachGradientTop` `#F7BE87`, `peachGradientBottom` `#EF9A56`,
   `darkSheet` `#161616`, `darkSheetElevated` `#1F1F1F`, `navActiveOnDark` `#FFFFFF`,
   `navInactiveOnDark` `#6E6E6E`, `textOnPeachPrimary` `#1A1A1A`, and — after the fix in 3 —
   `searchBarSurface` `#FFFFFF` sitting under its own `searchBarHairline`. The §3 category accent
   ramp was not sampled pixel by pixel; it reaches the screen only as an icon tint, so a wrong
   value there shows on the category list rather than in a token.
2. **`QuickActionCard` seam straddle — confirmed.** The seam sits at y=327 px. The cards run
   230–450 px, so each one begins 97 px above the seam and ends 123 px below it, on `#1F1F1F`.
   Nothing clips and the two canvases stay continuous behind them.
3. **The white search bar was broken, and is fixed.** `app_theme.dart:67` sets an app-wide
   `inputDecorationTheme` with `filled: true` and `fillColor: darkSheetElevated`. `TransactionSearchBar`
   did not opt out, so that fill painted over its white container and left a dark bar inside a
   2–3 px white rim — the exact inverse of the "do not darken the bar" decision in §2.1, and the
   one thing §2.1 says the bar must never be. The fix is `filled: false` on the bar's own
   `InputDecoration`. The hairline is now visible as specified: a 10 % black edge on a white 56 dp
   pill against the peach gradient, with the placeholder in `textOnPeachPrimary` on top of it.
4. **Sora installed — confirmed.** Bundled into the APK, listed in `FontManifest.json`, and the
   glyphs in `17-profil.png` are Sora rather than Roboto. It is the only `[DERIVED]` value in §2,
   so this item and the token item above are the same check.
5. **The bottom nav was missing off the tab screens, and is added.** Dompet and Laporan are pushed
   with `Navigator.push` from `home_screen.dart:100`, so they sit above `AppShell` and never
   inherited its bar: the band at y=1930–2062 measured 100 % `#161616` on both, against 0.9–2.0 %
   icon ink on the three tabs that do have one. They now use `SubRouteScaffold`, which keeps the
   Home slot lit — neither is a tab, so lighting one would claim a destination the user did not
   choose — and hands a tab choice back to the shell, because that is where the tab state lives.
   `AppBottomNavBar` remains a single widget; the comment in `app_shell.dart` was corrected, since
   it claimed the bar was declared exactly once.
