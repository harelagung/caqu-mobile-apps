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
| Scope tier | CRUD only. Budget, export, notifications, legal, and search are cut — see §6. |
| App lock | Off until the user turns it on in Profile. There is no first-run PIN. |
| Multi-wallet | The user creates wallets; `DompetScreen` is a `ListView` and the form has a wallet picker. A row's figure is summed from `transaksi`, never read from `dompet.saldo`. See §5.7. |
| Opening balance | Not offered. Balance is derived from transactions, so a stored opening figure is a second source of truth — `DATABASE.md` §3. |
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
| **A — Peach Header + Dark Sheet** | Home | Two `Expanded` halves at 50:50. The peach one carries the report summary and floats on it with no card; the dark one carries the 2×2 action grid. This is Mode B's structure with a summary header instead of a title bar — Home stopped being a full peach canvas when the summary moved up and the tiles moved down. |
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
const incomeOnPeach    = Color(0xFF07301C);   //  7.38:1  [FIX] replaces incomePositive
const expenseOnPeach   = Color(0xFF4A1F12);   //  7.14:1  [FIX] replaces expenseNegative
```

The peach pair is set as dark as it can go and still read as green and red. The first values
(`#0A4325` and `#632C1D`) measured 5.12:1 and 4.94:1 against `peachGradientBottom`; darkening them
reaches 6.51:1 and 6.30:1, which is the most contrast available before the hues collapse into black
and stop saying which direction a figure is. Note they are 1.03:1 *against each other*, by design:
they are never meant to be told apart by colour, only by the label beside them.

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
| `incomeOnPeach` on `peachBackground` | 7.38 | AAA body |
| `incomeOnPeach` on `peachGradientBottom` | 6.51 | AAA body, the binding end |
| `expenseOnPeach` on `peachBackground` | 7.14 | AAA body |
| `expenseOnPeach` on `peachGradientBottom` | 6.30 | AAA body, the binding end |
| `incomeOnPeach` on `darkSheet` (a peach token on the wrong canvas) | **1.25** | **FAILS** — and darkening it made this worse, 1.59 before. A peach token has to reach for `incomePositive` on the dark sheet; check the canvas, not the role. |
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
| `expenseOnPeach` on `darkSheetElevated` (Home tile) | **1.50** | **FAILS** — replaced |
| `incomeOnPeach` on `darkSheetElevated` (Home tile) | **1.45** | **FAILS** — replaced |
| `hairline` on `darkSheetElevated` (Home tile border) | **1.45** | fails 3:1 — accepted, see below |

**Accepted exception: the Home tiles.** `darkSheetElevated` on `darkSheet` is 1.10:1 and the
`hairline` border only lifts that to 1.45:1, both below the 3:1 of WCAG 1.4.11. The tiles cannot do
better without turning into light grey chips — `#242424` reaches 1.17:1, `#333333` 1.43:1, and
3:1 needs `#636363`, which is not a surface this design has. A control with an icon and a text
label inside it is a weaker case than a bare boundary, because the label and the 28 dp icon are
what identify the tile, and the border is what stops it melting into the sheet. Their accents are
the dark pair, which clears 4.5:1 on the fill.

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
| `bodyLarge` | 15 | 500 | Transaction title |
| `bodyMedium` | 14 | 400 | Category and date subtext, field labels |
| `bodySmall` | 12 | 400 | Timestamps, helper text, status |
| `amountHero` | 44 | 700 | The one focal point of the Home peach half: "Sisa Uang" |
| `amountSubtitle` | 24 | 700 | The Home pair of totals, `amountLarge` beside it would not fit |
| `amountLarge` | 20 | 700 | Summary card totals, detail screen amount, the form's amount field, the PIN keypad, Dompet's balance, Laporan's total |
| `amountMedium` | 15 | 700 | Amount in a list row, `amountMedium` is 700 not 500 so it holds up against `bodyLarge` next to it |
| `caption` | 11 | 400 | App version, disclaimers, "Tanpa Kategori", "Tanpa dompet" |

`amountHero` exists because 20 dp is a figure beside other figures, and "Sisa Uang" is the one
number the Home screen is about. It is the only style in this table set above 26 dp, and it is used
exactly once in the app. `incomeOnPeach` (6.51:1) and `expenseOnPeach` (6.30:1) clear the 3:1 that
44 dp large text needs against `peachGradientBottom`, the darkest end it can sit on.

`amountSubtitle` is its own size rather than a wider `amountLarge`, because the Home pair has
176.5 dp per column: 20 dp fills 132 dp, 24 dp fills 158 dp, and 28 dp would need 185 dp and be
shrunk by its own `FittedBox`. `amountLarge` stays at 20 for its five other callers, the narrowest
of which is the Riwayat summary card at 160.5 dp per column. Do not merge the two.

**Hierarchy on the peach half is by size, not by contrast.** The labels sit at `textOnPeachPrimary`
7.81:1 and the amounts at 6.30 to 6.51:1, so the smaller text is the higher-contrast one. That is
deliberate: everything on this canvas clears the large-text threshold of 3:1 with room to spare,
and the 44 dp figure wins by being three times the size of its own label, not by being darker.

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
| `CategoryTile` | `lib/widgets/category_tile.dart` | Home grid, on the dark sheet. `darkSheetElevated` fill with a 1 px `hairline` border — the fill alone is 1.10:1 and is not an edge; see §2.1. Icon tinted with the tile's semantic colour, label bottom-left at `titleLarge` in `textOnDarkPrimary`. Receives colour as a parameter and it must be the pair for the surface the tile is on: the peach accents are 1.45–1.50:1 on `darkSheetElevated` and invisible there. It must not import `features/`. |
| `MonthlySummaryCard` | `lib/widgets/monthly_summary_card.dart` | Inside the dark sheet on Riwayat. `darkSheetElevated` background, `radiusCard`. Period label, then total expense and total income side by side at `amountLarge`, then a net-change line. The brief called for decorative chart artwork behind the content; keep it at under 6% opacity or drop it. Home does **not** use this one: its summary sits on the peach header, so it needs the peach tokens and no card behind it. See §5.3. |
| `TransactionListItem` | `lib/widgets/transaction_list_item.dart` | Leading 40 dp rounded square using the §3.1 pattern. Title `bodyLarge`, subtext `bodySmall` (category for an expense, wallet for an income — §5.4), trailing amount `amountMedium` with `+`/`−` prefix in the semantic colour. Sized for a swipe target. Feature-agnostic: the caller passes the subtitle, because which one it is depends on the row, not on the widget. |
| `ProfileHeader` | `lib/widgets/profile_header.dart` | Greeting, name, circular avatar top-right in the peach header, pencil beside it. Avatar is a colour chip with the first letter, not a photo. The chip carries a 2 dp `navInactiveOnPeach` ring: a light tint on the peach header measures 1.09:1 with no ring, which is not an edge. |
| `QuickActionCard` | `lib/widgets/quick_action_card.dart` | Overlaps the peach/dark seam via `Stack` plus `Transform.translate`. **Highest layout risk in the app — build and check this one on a device first.** |
| `SettingsMenuTile` | `lib/widgets/settings_menu_tile.dart` | Icon, label, optional chevron, optional leading dot. 56 dp. Takes an optional `trailing` widget for a row that owns a control instead of navigating; it wins over the chevron, which on a switch row would promise a destination the row does not have. |
| `AppBottomNavBar` | `lib/widgets/app_bottom_nav_bar.dart` | Four icon slots with 8 dp clearance below plus the bottom system inset. Takes the active index and an `onTap`. Takes explicit active/inactive colours as parameters — the bar is used on both canvases. |
| `SubRouteScaffold` | `lib/widgets/sub_route_scaffold.dart` | The bar and the home indicator for a screen pushed above `AppShell`. Holds `activeIndex: 0`, because a pushed screen is not a tab, and pops back to the shell on a tab tap so the shell keeps owning the tab state. |
| `SheetScreen` | `lib/widgets/sheet_screen.dart` | The peach header plus the dark sheet body every Mode B screen is built from. A screen passes either a `title` or a custom `header` with its `headerHeight`, and an optional `leading`. A `leading` centres the title, because a back arrow on the left would otherwise push a left-aligned title off centre. A tab passes no `leading` and keeps the title against the left edge next to its actions: there is no previous screen to return to, so a back arrow there would be a control that cannot do anything. |
| `SheetBackButton` | `lib/widgets/sheet_back_button.dart` | The header back affordance for a pushed `SheetScreen`. `arrow_back` in `textOnPeachPrimary` at the default 48 dp `IconButton` size, `maybePop` back to the shell, labelled `Kembali`. One widget rather than an `IconButton` written twice, because the glyph, the colour and the announced label have to agree between Dompet and Laporan. Modals use `Icons.close` instead — see §5.6. |
| `PeriodChip` | `lib/widgets/period_chip.dart` | Pill with a label and a caret, dropped into a `peachBackground` fill by the caller. Riwayat only, as a dropdown trigger. Home uses its own three-way `_PeriodSegments` instead — same filter, but the choice itself is on screen; see §5.3. |
| `FilterSheet` | `lib/features/transaction/presentation/filter_sheet.dart` | Category, type, and period. Returns a value; holds no state of its own beyond the open/close animation. |
| `SortSheet` | `lib/widgets/sort_sheet.dart` | Four options, single select. |
| `ConfirmDialog` | `lib/widgets/confirm_dialog.dart` | Title, body, cancel/destructive pair. The destructive action uses `expenseOnPeach` on light and `expenseNegative` on dark — pass the colour in, do not read the ambient theme. |
| `EmptyState` | `lib/widgets/empty_state.dart` | Icon, title, body, optional action. The body names the active filters when filters are on, and on Dompet the action is the create-wallet dialog. |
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

**This screen only exists once a PIN has been set.** `CaquApp` routes on
`pinConfiguredProvider`: no PIN goes straight to `AppShell`, a PIN goes to `_ShellWithLock`, which
keeps the shell built underneath this screen so unlocking costs a repaint rather than a rebuild.
That is also why the tiles are still in the tree while locked, and why PRD US-2's "no transaction
data" is a claim about the screen and not about the tree.

### 5.2 Create PIN (Mode C)

Same shell as Lock, with two states: enter, then confirm. One indicator row, an error line
underneath, and a back affordance that returns to the enter state with digits cleared.

**Pushed, never a root route.** It used to be the `home:` branch for a first run with no PIN, which
no longer exists. As a pushed route the tree under it does not swap when the PIN lands, so it pops
itself once `pinConfiguredProvider` has been refreshed. The gate is two branches now, and the
"configured" one is the only one that ever shows a lock.

### 5.2.1 Root gate

`CaquApp`'s `home:` is a switch on `(databaseReady, pinConfigured)`, and it has three outcomes, not
two. `_Splash` is the loading branch; a failure in either provider renders `ErrorState` with
"Coba lagi", which invalidates both. A failed `openDatabase` used to be invisible: `databaseReadyProvider`
retried on the default unlimited schedule and `AsyncError` fell into the same branch as
`AsyncLoading`, so a database that would never open left the app on the splash with nothing in the
log. `DATABASE.md` §7 has the incident that made it obvious.

This is why the splash carries no message and no action: a screen with neither is only correct for a
wait that always ends, and the gate's wait does not always end.

### 5.2.2 Native launch screen

The Android launch screen that runs before Flutter draws anything is `darkSheet` too, so the handoff
has no flash. On API 31+ that is `android:windowSplashScreenBackground` in `LaunchTheme`; below 31 it
is `@drawable/launch_background`, the same colour in a layer-list. `NormalTheme` carries the same
colour because `?android:colorBackground` is white under `Theme.Light` and shows through the gap
between the splash being torn down and Flutter's first frame.

Two of those are load-bearing in ways that look redundant. Both `drawable/` and `drawable-v21/` set
the colour, because `minSdk 24` means the v21 copy always wins. And `values-night/styles.xml`
repeats the splash attributes instead of there being a `values-v31/`: night mode outranks a version
qualifier, so a v31-only override would lose on an API 31+ device in dark mode and silently drop
back to `windowBackground`.

The Dart token cannot be read from native XML, so `#161616` is duplicated in `res/values/colors.xml`
as `splash_background`, the same way `peachBackground` is already duplicated as
`ic_launcher_background`. Change one and you owe the other.

The native splash shows the launcher icon, which is peach with the wordmark glyph; `_Splash` shows
the `Caqu` wordmark as text. Android 12+ requires an icon on the splash, so the swap from icon to
text at handoff cannot be removed in XML — if it ever reads as a defect, it is `_Splash` that needs
to change, not the themes.

### 5.3 Home (Mode A)

```
[peachBackground with a subtle vertical peachGradientTop → peachGradientBottom]
  ┌ top slot, flush under the status bar ────────────────┐
  │ _PeriodSegments: Bulan Ini | Bulan Lalu | Semua      │ 48 dp, one segment filled
  └──────────────────────────────────────────────────────┘
                       ↕ Spacer
  "Sisa Uang"                                            bodyMedium, textOnPeachPrimary
  +/− Rp …                                              amountHero 44, incomeOnPeach / expenseOnPeach
                       ↕ Spacer
  ————————————————— hairline —————————————————
  Pengeluaran                    Pemasukan              bodyMedium + amountSubtitle 24
  (expenseOnPeach)               (incomeOnPeach)
[darkSheet, 32 px rounded top]
  Grid 2x2, centred:
    CategoryTile(Pengeluaran)  CategoryTile(Pemasukan)
    CategoryTile(Dompet)       CategoryTile(Laporan)
AppBottomNavBar(Home active, dark colours)
```

**The peach half is three vertical slots, not one centred block.** The period control is flush to
the top, the net holds the middle, and the pair of totals sits at the bottom against the seam. Two
`Spacer`s do the distributing, which puts the middle slot at true centre only when the top and
bottom blocks are the same height; they are not (48 against 70), so on a 432 x 864 dp device the
net's label measures 22 dp above centre. `AppSpacing.md` below it keeps the pair off the seam.
Measured on `Pixel_3a_XL_API_35`: segments at y 100–220 px, the net label at 411–461, the pair at
838–970, peach ending at 995.

**The two halves are one `Expanded` each, so they are always equal height.** This is the whole
structure of the screen: a summary above, the four actions below, split 50:50. The grid is 302 dp
tall by aspect ratio, which on a short screen is more than half the screen, so the dark half is a
scroll view with a `minHeight` of the viewport — centred when it fits, scrollable when it does not.
The peach half carries 194 dp of fixed content inside the 308 dp the insets leave it, so its two
`Spacer`s have roughly 57 dp each and it cannot overrun.

**The period is a control here, not a label.** Before the segments the summary was a dead end: the
only way to change the period was to leave for Riwayat, so the one number the peach half exists to
show could not be asked a different question. `_PeriodSegments` writes the shared filter, so
Riwayat and Laporan follow it — one period, one truth. It is segmented rather than a `PeriodChip`
dropdown because with three named options a menu is a detour; `radiusCard` rather than a pill
because it is a control with a chosen state, not a chip. The selected segment is the only near-black
thing on the peach half, so the current period is readable without a label above it, and the three
named periods need no label of their own. A custom range from the date picker has no segment to
light up, so the text label comes back for that case alone; a control with nothing selected and no
explanation reads as broken.

The summary has no card behind it. Mode A's rule is that content floats directly on the canvas, and
a filled panel on a gradient is the one thing that would flatten the header. It fails to
`ErrorState(canvas: peach)` and not to zeros: a zero that quietly means "the read failed" is the
one number someone checking their spending cannot afford to be wrong about. The segments stay live
through loading and error, because choosing a period is a valid action in both.

**No chart on this header, and that is measured rather than taste.** A donut of expense per
category cannot be drawn on peach: the eight category colours are built for a dark tile (§3.1) and
measure 1.01:1 to 1.88:1 on the gradient — the arcs would not render. They also cannot hold 8
segments on any canvas, because 12 of the 28 pairs sit below 1.3:1 against each other
(`Belanja`/`Pendidikan` 1.05, `Hiburan`/`Lainnya` 1.05) and adjacent arcs touch. `Laporan` answers
this question with bars for exactly that reason; see §5.8. A two-segment income/expense ring fails
too: `incomeOnPeach` and `expenseOnPeach` are 1.04:1 against each other.

The tile accents are the dark pair, not the peach one. `expenseOnPeach` measures 1.50:1 and
`incomeOnPeach` 1.45:1 on `darkSheetElevated`, so the peach tokens are invisible on a tile that now
sits on the sheet. This is the same reason the tiles carry a `hairline` border — see §2.1.

`AppShell` owns the nav bar and paints it below the IndexedStack, so its backdrop is
`scaffoldBackgroundColor` — `darkSheet` on every screen, Home included. The peach is a header here,
not the bar's canvas.

### 5.4 Riwayat (Mode B)

```
[peach header: "Riwayat", filter icon, sort icon]
[darkSheet]
  PeriodChip ("Bulan Ini ▾")
  MonthlySummaryCard
  TransactionListItem, grouped by date with a bodySmall date heading
  FAB (add)
  AppBottomNavBar(Riwayat active, dark colours)
  HomeIndicatorBar
```

One filter state drives the period chip, the summary card, and the list. They cannot disagree.

**The list row's subtitle is the category for an expense and the wallet for an income.** Income has
no category — the form does not ask for one — so labelling every income "Tanpa Kategori" would
render a state the user can no longer create, and the row would carry a phrase arguing with the
form. A detached wallet reads "Tanpa dompet" in the same slot, because a null there is a real state
(DATABASE.md §3) rather than a missing one. The detail screen follows the same rule: `Kategori` is
an expense's row alone, and `Dompet` is both types'.

### 5.5 Transaction detail (Mode C)

```
[light surface]
  back, title "Detail", delete icon
  40 dp category icon, tinted
  judul, amountLarge, semantic colour
  rows: Dompet, Tanggal, Tipe, [Kategori when it is an expense], Catatan
  filled button "Edit" full width
```

Read-only. Edit and Delete are the only actions.

**Rincian belanja.** A trigger row below the rows, shown only when the transaction has item
rows: `Rincian (N)` at `bodyMedium` plus `Jumlah rincian Rp …` at `bodySmall`, with a chevron.
Tapping it pushes a full page with one row per item: name at `bodyMedium`, `×qty` at
`bodySmall` in `textOnDarkSecondary`, line total right-aligned at `bodyMedium`, and the same
sum line at the bottom. The sum is informational only: it may differ from the amount at the
top, the top amount is the authority, and the sum never overwrites it. A transaction with no
items shows no trigger at all, not an empty state: most rows have no items and a permanent
row would tax every detail view for the few that do. The items live on their own page rather
than inline because the inline rows pushed the form's save button out of the viewport.

### 5.6 Transaction form (Mode C)

```
[light surface]
  app bar: "Tambah Transaksi" / "Edit Transaksi", close
  amount field, amountLarge, numeric keyboard, centred
  amount caption: "Pengeluaran" / "Pemasukan", 8 dp below the field,
    in the direction's colour
  type segmented control, disabled when editing
  title field
  category picker row → bottom sheet   (expenses only)
  wallet picker row → bottom sheet
  date row → date picker, max is today
  note field, 3 lines
  filled button "Simpan"
```

**The `Dompet` row is shown for both types, and `Kategori` for expenses only.** A category answers
"what was this for", which is a question only an expense raises. A wallet answers "where did this
go", which every movement of money raises, so the row is not conditional. Both are required, and
neither is pre-filled: the row reads "Pilih kategori" or "Pilih dompet" until the user chooses.
Defaulting the wallet to the first row would be an invisible decision about whose money it is.

Neither requirement is announced while the user is still typing. The first tap on "Simpan" sets a
submitted flag, and from then on the empty row shows its message in the decorator's `errorText`
slot — the same slot `TextFormField` uses, and the same height whether or not it is filled, so a
row that complains does not push the button off the screen.

The wallet row has a third state, and it is not an error state: with no wallet in the database it
reads "Buat dompet dulu" and opens the same name dialog the Dompet screen uses. A form that
requires a wallet must offer a way to make one, or it is a dead end that only the Profile screen
can unlock. The created wallet is selected immediately and the row reads its new name.

**A wallet cannot be driven negative by the form.** On an expense, a wallet whose balance is less
than the amount in the field is disabled in the picker — `ListTile.enabled: false`, name and
balance in `navInactiveOnDark` — rather than hidden, so the balance column reads as the reason.
Each row carries its balance as a subtitle (`bodySmall`, `textOnDarkSecondary`, signed by
`formatRupiahBalance`). The check uses the amount as it stands when the sheet opens; an empty or
unparseable field disables nothing, because the amount validator is what refuses that. When
editing, the stored expense's own amount is added back to its wallet before the check: the
balance already has it subtracted, and without the correction the row would refuse the wallet it
already lives in. When every wallet is short the sheet says "Tidak ada dompet dengan saldo cukup."
(`bodySmall`, `expenseNegative`). Income never restricts a pick, because income adds to a balance.

The picker is the primary guard, but the amount can change after a wallet is chosen. `Simpan`
re-checks and refuses with "Saldo dompet tidak cukup" in the wallet row's error slot, the same
slot and height the empty-wallet message uses. A save that would overdraw is not a save.

Amount is the largest thing on the screen because it is the field users look for.

The caption under the amount repeats the direction the segmented control already shows, in the same
colour, so a glance anywhere on the upper screen reads the same answer. It sits 8 dp below the
field, not flush against it: at 0 dp it was read as part of the field's contents rather than as a
label for the choice below. The 8 dp is `AppSpacing.sm`, the same gap the type control leaves, and
it is a `SizedBox` in the column rather than field padding, because padding would have moved the
amount itself.

The type control is two equal halves, not two segments sized to their labels. "Pengeluaran" and
"Pemasukan" need 381 dp at their natural size and the row has 353 dp on the narrowest phone this
ships on, so the split follows the available width instead of the words. The label is `bodySmall`
(12 sp) and may ellipsize; 14 sp does not fit twice across 353 dp at any padding that does not
look cramped. Found by T26 on the 393 dp test viewport.

Each half carries a 16 dp direction arrow — up for Pengeluaran, down for Pemasukan — in that
direction's own colour, so the two halves differ before either is tapped. It is the same arrow and
the same pairing as the Home tiles (§5.2), which is the point: the form asks the same question the
tiles answer, and a second icon vocabulary would make the user re-learn it. The arrow is a UI
graphic rather than text, so it only needs 3:1, and both pairings are above 5.4:1 regardless.

The arrow's colour is per canvas like the amount field's. Unselected on the dark sheet it is
`expenseNegative` / `incomePositive`; on the peach fill it is `expenseOnPeach` / `incomeOnPeach`,
because `expenseNegative` on peach is 1.54:1 and would vanish. Disabled, when the form is editing
a stored row, both arrow and label fall to `navInactiveOnDark` — the control is not merely
non-interactive there, the state is a recorded fact.

The label is centred inside its half, next to its arrow. The half is wider than its content, and
left-aligning a label in a fixed-width segment reads as a misaligned pair rather than two choices.

**Scan Struk (receipt scan, expense create only).**

- The "Scan Struk" action appears on "Tambah Transaksi" in create mode and expense type only;
  hidden when editing or on income.
- Disabled state: when the API URL is unconfigured or the device reports no connection, the action
  is disabled with the helper text "Butuh koneksi internet" in `bodySmall`; the rest of the form
  is unchanged.
- Progress state: `LoadingState` with the text "Membaca struk..."; the form beneath stays mounted
  but is not submitted until the request settles.
- Consent dialog: a `ConfirmDialog` titled "Kirim foto struk?" with the AI-service wording and
  the actions "Batal" / "Lanjutkan"; shown only until accepted once under `scan_consent_v1`.
- Source sheet: a bottom sheet with exactly two rows, "Ambil Foto" and "Pilih dari Galeri" for one
  photo only, in `bodyMedium` with `spacingMd` padding and `radiusCard`; dismissing the sheet or
  cancelling the picker ends the flow silently with no message and no network call.
- Prefill leaves `dompet` untouched and never saves; result notices use `bodySmall`: "Periksa hasil
  scan sebelum menyimpan." on full results, "Sebagian data tidak terbaca. Lengkapi sendiri." on
  partial results; failure messages follow the copy table and never contain a status code, a URL,
  a token, or a stack trace.

**Rincian belanja (scan results only).** When a scan returned item rows, a single trigger row
appears below the note field: `Rincian Struk` with `N baris • Rp …` and a chevron, built from
the same row component as the category and wallet rows. Tapping it pushes a full page with one
editable row per item (name field, quantity, unit price, delete affordance) plus the
`Jumlah rincian Rp …` info line the detail page shows. Rows are separated by a `hairline`
`Divider`: padding alone let adjacent rows read as one block. Each editable row carries its
own read-only `Total Rp …` (`bodySmall`, right-aligned, `Qty × harga`, a dash until the row
parses) so a row's contribution is visible where it is edited; the section sum stays the
closer. A scanned tax becomes a fee row only when the receipt's prices do not already include
it: the same editable row minus the quantity field — its label is `Keterangan` and `Harga`, and
it keeps a delete affordance — because the scan returns it as one lump sum with nothing to count.
When the read rows already sum to the total (a single "Total" line, prices tax-inclusive), the
fee row is skipped so the tax is never counted twice. Every other row is a good and keeps `Barang`,
`Jumlah`, and `Harga satuan`. A `Tambah Lainnya` button (outlined, full width, `Icons.add`,
same treatment as `Tambah Dompet`) sits under the rows and appends a blank good. When the scan
also read a `discount`, the page lists it under the sum as a `Diskon` row and closes with a
`Total` row that is the row sum minus discount, so the amount paid is visible. The page edits a
working copy: `Simpan` validates the rows, returns them, and the form writes the sum adjusted by
the scan's discount into its amount field — a zero sum leaves the amount alone, so clearing
every row can never blank a nominal the scan read correctly. Closing with unsaved edits, by
the close button or the system back, asks first via `ConfirmDialog` (`Perubahan belum
disimpan?`): `Batal` discards the edits and returns to the form, `Tetap disini` keeps the
page open. The dialog never saves; `Simpan` is the only commit path. A row whose name is
emptied is dropped on save, not saved as a blank line. The manual form has no such row — the
trigger appears only as a scan result, and only when the scan returned at least one valid row.

### 5.7 Dompet (Mode B)

```
[peach header: back icon at the left, "Dompet" centred]
[darkSheet]
  balance block: label "Saldo" at caption, value at amountLarge
  "Dompet" heading
  wallet rows: icon, name, that wallet's balance, chevron
  "Tanpa dompet" row, when any transaction has no wallet
  outlined button "Tambah Dompet", full width
  SubRouteScaffold(Dompet is not a tab — reached from Home, so the active slot stays Home)
```

With no wallet at all the list is replaced by an `EmptyState` — "Belum ada dompet" — whose
action is the same create dialog. The heading and the button are for the case where the list has
rows.

**The list is always rendered, including with one wallet.** An earlier version hid it until a
second wallet existed, because a single row repeated the balance block above it and two numbers
that cannot differ are noise. That is still true of the *figure*, and no longer true of the
*screen*: the user creates wallets here now, and a list that appears only after it already has two
entries is a list that cannot receive the second one. The row is a list of what exists, and
`Rp 0` next to the balance is the correct reading of a wallet nobody has spent from yet.

**A row's figure is summed from `transaksi`, never read from the `dompet.saldo` column.** The
column is 0 on every row and nothing writes it; reading it is how this screen once showed `Rp 0`
beside a real balance. The figure comes from
`SUM(CASE WHEN tipe = 'income' THEN nominal ELSE -nominal END)` grouped by `dompet_id` — the shape
of `Q_BALANCE` in `DATABASE.md` §5.4, grouped. A negative balance renders negative; clamping it
would tell someone in debt that they are not.

**"Tanpa dompet" is the remainder, and it is a real row.** Two things produce a transaction with
no wallet: a wallet delete, and any row written before the picker existed. The balance block
counts all of them and the wallet rows do not, so without this row the two numbers on the screen
disagree — the exact defect that got the single-wallet list hidden. It appears whenever the sum is
not zero, even with no wallets left, because deleting the last one moves the money here rather
than making it vanish. It has no chevron: there is no sheet behind it, and a chevron promises a
destination. The icon is the same `help_outline` the Riwayat list uses for a null category.

Tapping a row opens a two-item sheet — "Ubah nama" and "Hapus dompet" — rather than putting a
trash icon on every row, where a mis-tap destroys a wallet. The delete asks for confirmation and
states how many transactions are about to be detached, counted at that moment. Two dialogs deep
is the price of not putting a destructive control on a row that is also the primary read of the
screen.

### 5.8 Laporan (Mode B)

Dial: ENERGY 1 / RHYTHM 1 / MOTION 1. Uniform and quiet, like the rest of the sheet screens.

```
[peach header: back icon at the left, "Laporan" centred]
[darkSheet]
  direction segmented control: [Pengeluaran] [Pemasukan]
  row: custom-range dates (left) + "Pilih tanggal" trigger (right)
  hero, for the chosen direction:
    "Total pengeluaran" + amountSubtitle + "N kategori" | ring 132 dp
    or "Total pemasukan" + amountSubtitle + "N dompet" | ring 132 dp
  ranked rows, largest first:
    name              amount        share %
    [proportional bar, 10 dp, FractionallySizedBox]
  pinned above the nav bar (hairline top border):
    period segmented control: [Bulan Ini] [Bulan Lalu] [Semua]
  SubRouteScaffold(active = Home, since Laporan is reached from Home)
```

The direction toggle is the report's lens: Pengeluaran groups by category (`Q_BREAKDOWN`),
Pemasukan groups by wallet (`Q_INCOME_BY_WALLET`), because income carries no category. It is two
local states, not two screens, and it resets to Pengeluaran on each visit. Both controls are the
same segmented control, so the screen speaks one vocabulary; the order is what then when.

The period control writes the one shared filter, so a range chosen here is the range Home and
Riwayat describe too. The three named periods are a segmented control, the same control Home
already uses. They are **pinned above the nav bar**, in a strip with a `hairline` top border, so
the period stays a live control while the report scrolls; the custom range is a separate trigger
that keeps its line under the direction control, because a custom range is a different kind of
choice, not a fourth segment. Four pills wrapped to two rows on the target width, which is why
the date trigger does not sit in the strip. `Pilih tanggal` delegates to `showDateRangePicker`; the stored
range is half-open, so the picker is seeded with the exclusive end pulled back one day and clamped
to today, because the current month ends in the future and the picker rejects an initial range
past `lastDate`.

The hero makes the total the screen's one focal point and puts the ring beside it as its visual
explanation, rather than centring a ring with the figure in its hole. There is exactly one chart
below, the ranked rows, and their proportional track is the bar chart: a second bar chart and a
mini bar per row would say the same thing three times. The ring is `CustomPaint` and the bars are
layout (`FractionallySizedBox`); no plotting package. See `AGENTS.md` §9.

A wallet has no stored colour (see §3.1 for categories, which do). The Pemasukan ring and bars
therefore use one hue stepped by rank: the largest wallet is full peach and each smaller one
recedes toward the sheet. That is a sequential encoding, honest for an ordered list, and it keeps
the report on one accent instead of inventing a palette for a table that has none.

### 5.9 Profile (Mode B)

```
[peach header: ProfileHeader, profileHeaderHeight]
[darkSheet, QuickActionCards straddling the seam]
  QuickActionCard(Kategori) | QuickActionCard(Dompet) | QuickActionCard(Bantuan)
  SettingsMenuTile("Kunci Aplikasi", trailing: Switch)
  SettingsMenuTile("Ganti PIN")            <- only while the lock is on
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
Kunci Aplikasi  -> Switch; off -> confirmDialog, on -> CreatePinScreen
Ganti PIN       -> ChangePinScreen        (Mode C, PinScreenShell; only while on)
Hapus Semua Data -> AlertDialog            (dark canvas, destructive; PIN field only while on)
Tentang Caqu     -> bottom sheet           (darkSheetElevated)
```

The switch is the whole feature. Off is the shipped default, so the row is what a user reaches for
when they decide a shared phone needs one, and turning it off is the destructive direction: it
deletes the hash and the salt through `PinRepository.clearPin`, so nothing is left in the store to
unlock and no separate "disabled" flag can disagree with what is on disk. The confirmation names
both consequences, because the second one is not obvious: without a lock there is no PIN to ask for
before the destructive wipe either.

"Ganti PIN" is absent rather than disabled when the lock is off. There is no PIN to change, and a
row that exists to do nothing is a promise the screen cannot keep.

The `Switch` is painted from the tokens rather than left on the M3 default, whose rounded-rectangle
thumb reads as a slider and ignores the app's type.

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
| Home summary | 24 dp bars in both slots, segments stay live | — | `ErrorState` peach, retry invalidates `monthlySummaryProvider` |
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
| Search | The white search bar was on Home. Reordering Home into a 50:50 summary-and-grid split removed it, and it was the only entry point to a text search, so the feature went with it. Narrowing is by category, type, and period in the filter sheet instead. See `PRD.md` US-7. |
| `transfer` type | Only `expense` and `income`. |
| Chart library | Not cut any more, but still no plotting package: the Laporan donut and bars are hand-drawn from `CustomPaint` and layout. See §5.8. |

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
