# DESIGN.md — Caqu

> App: **Caqu** (Catatan Saku) — offline personal expense tracker for Android.
> Base: Material 3, heavily overridden. No `ColorScheme.fromSeed` for the app palette — the
> canvas colours below are not a Material colour scheme, and forcing them through one breaks the
> brand/sheet split.
>
> **[DECISION] Light + teal, with a user-chosen dark mode.** The app shipped dark + peach through
> T27, then rethemed to light + teal in one cross-layer change (tokens, theme, category ink, status
> bar, Android assets); T28 then added a second palette and an Otomatis/Terang/Gelap choice in
> Profile, stored in `theme_choice_v1`. Widgets read `context.palette`, not `AppColors` directly.
> `docs/screenshots/` still shows the dark + peach builds and is obsolete; do not re-take the
> screenshots.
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
| Scope tier | CRUD plus a SAW savings ranking. Budget, export, notifications, legal, and search are cut — see §6. |
| App lock | Off until the user turns it on in Profile. There is no first-run PIN. |
| Multi-wallet | The user creates wallets; `DompetScreen` is a `ListView` and the form has a wallet picker. A row's figure is summed from `transaksi`, never read from `dompet.saldo`. See §5.7. |
| Opening balance | Not offered. Balance is derived from transactions, so a stored opening figure is a second source of truth — `DATABASE.md` §3. |
| Row tap on a transaction | Opens a read-only detail screen with Edit and Delete. Not inline edit, not a no-op. |
| Default Riwayat period | Bulan Ini. |
| Savings ranking | SAW over four criteria, with the questionnaire weights fixed in code. Reached from Laporan; see §5.8.1. |

**The 4 Home tiles are not passive navigation.** Pengeluaran and Pemasukan open the transaction
form with the type already set; Dompet and Laporan open their screens. This is a `[DECISION]` that
replaces a plain "browse" grid.

---

## 1. Design concept: Split Canvas

Two background modes, never mixed on one screen. **Every new screen must declare which mode it
uses before it is built.**

| Mode | Screens | Structure |
|---|---|---|
| **A — Brand Header + Sheet** | Home | Two `Expanded` halves at 50:50. The brand one carries the report summary and floats on it with no card; the sheet one carries the 2×2 action grid. This is Mode B's structure with a summary header instead of a title bar — Home stopped being a full brand canvas when the summary moved up and the tiles moved down. |
| **B — Header + Sheet** | Riwayat, Dompet, Laporan, Profile, Prioritas Hemat | Top 18–22% is brand (status bar, page title, optional profile row). Below it one large sheet container with 32 px rounded top corners holds all content. Prioritas Hemat is pushed from Laporan and carries a back arrow, not the bottom nav. |
| **C — Full screen** | Lock, Create PIN, transaction form, category form, detail | Neither canvas. Full-bleed, one background, chosen to suit the task. |

Pinch the two modes together and the app stops looking designed. Commit to one per screen.

---

## 2. Tokens

### 2.1 Colour

#### Mode A — brand canvas

```dart
const brandGradientTop     = Color(0xFF5EEAD4);
const brandGradientBottom  = Color(0xFF2DD4BF);
const brandBackground      = Color(0xFF2DD4BF);
const brand                = Color(0xFF0F766E);
const onBrand              = Color(0xFFFFFFFF);
const textOnBrandPrimary   = Color(0xFF0F172A);
const textOnBrandSecondary = Color(0xFF134E4A);
const segmentTrackOnBrand  = Color(0x1FFFFFFF);
```

#### Mode B — sheet

```dart
const sheet            = Color(0xFFF8FAFC);
const sheetElevated    = Color(0xFFFFFFFF);
const hairline         = Color(0xFFE2E8F0);
const textPrimary      = Color(0xFF0F172A);
const textSecondary    = Color(0xFF475569);
const navActive        = Color(0xFF0F766E);
const navInactive      = Color(0xFF64748B);
const navGlass         = Color(0xB3FFFFFF);
const inputBorder      = Color(0xFF64748B);
const segmentTrack     = Color(0x140F172A);
```

#### Mode B — sheet, dark

The brand canvas above is identical in both modes; only the sheet goes dark. Category hues are
shared — the tile blend base and the ink direction are what change per brightness, see §3.

```dart
const sheet            = Color(0xFF0F172A);
const sheetElevated    = Color(0xFF1E293B);
const hairline         = Color(0xFF334155);
const textPrimary      = Color(0xFFF1F5F9);
const textSecondary    = Color(0xFF94A3B8);
const navActive        = Color(0xFF2DD4BF);
const navInactive      = Color(0xFF94A3B8);
const navGlass         = Color(0x991E293B);
const inputBorder      = Color(0xFF94A3B8);
const incomePositive   = Color(0xFF4ADE80);
const expenseNegative  = Color(0xFFF87171);
const segmentTrack     = Color(0x1FFFFFFF);
```

`navActive` cannot stay `brand` in the dark: it measures 3.41:1 on the dark sheet, too dim for
the lit tab, so the lit tab uses `brandBackground`. `inputBorder` and the focused border follow
the same move for the same reason. `navInactive` moved from `#64748B` to `#94A3B8` when the nav
bar became a floating glass pill: at 90% opacity `#64748B` measures 2.77:1 on the pane, below the
3:1 a UI icon needs, while `#94A3B8` measures 5.31:1. The snackbar is
`sheetElevated` with near-white text rather than near-black — a `#0F172A` snackbar would melt
into a `#0F172A` sheet.

#### Semantic — amount colours

One pair for the sheet, plus dark variants for the brand header. The sheet pair on the
gradient fails outright: `expenseNegative` on `brandGradientBottom` is unusable, so figures on
the header use the `OnBrand` variants, measured against both gradient ends.

```dart
// on the sheet
const incomePositive   = Color(0xFF15803D);   //  4.79:1
const expenseNegative  = Color(0xFFB91C1C);   //  6.18:1

// on the brand header
const incomeOnBrand    = Color(0xFF064E3B);   //  5.22:1, the binding end
const expenseOnBrand   = Color(0xFF7F1D1D);   //  5.38:1, the binding end
```

The `OnBrand` pair is set as light as it can go and still clear 4.5:1 on the darker gradient end
(`#2DD4BF`): `incomeOnBrand` measures 6.57:1 on `#5EEAD4` and 5.22:1 on `#2DD4BF`; `expenseOnBrand`
6.77:1 and 5.38:1. They are close against each other by design: they are never told apart by
colour, only by the label beside them.

`error` reuses `expenseNegative`. Validation messages sit on light surfaces everywhere, so one
value covers them.

#### Contrast audit

Measured, not assumed, with `contrast-check.py`. WCAG AA needs 4.5:1 for body text and 3:1 for
large text and UI icons. Gradient backgrounds are measured at both ends; the binding end is noted.

| Token pair | Ratio | Verdict |
|---|---|---|
| `onBrand` on `brand` (filled button) | 5.47 | AA body |
| `textOnBrandPrimary` on `brandGradientTop` | 12.07 | AAA |
| `textOnBrandPrimary` on `brandGradientBottom` | 9.59 | AAA |
| `textOnBrandSecondary` on `brandGradientTop` | 6.41 | AAA body |
| `textOnBrandSecondary` on `brandGradientBottom` | 5.09 | AAA body, the binding end |
| `incomeOnBrand` on `brandGradientTop` | 6.57 | AAA body |
| `incomeOnBrand` on `brandGradientBottom` | 5.22 | AAA body, the binding end |
| `expenseOnBrand` on `brandGradientTop` | 6.77 | AAA body |
| `expenseOnBrand` on `brandGradientBottom` | 5.38 | AAA body, the binding end |
| `textOnBrandPrimary` avatar ring on `brandGradientBottom` | 9.59 | edge, passes |
| selected segment text `brandGradientTop` on `textOnBrandPrimary` | 12.07 | AAA |
| `textPrimary` on `sheet` | 17.06 | AAA |
| `textSecondary` on `sheet` | 7.24 | AAA body |
| `navActive` on `sheet` | 5.23 | AAA body |
| `navActive` on `sheetElevated` | 5.47 | AAA body |
| `navInactive` on `sheet` | 4.55 | AA body |
| `navInactive` on `sheetElevated` | 4.76 | AA body |
| dark `textPrimary` on dark `sheet` | 16.30 | AAA |
| dark `textPrimary` on dark `sheetElevated` | 13.35 | AAA |
| dark `textSecondary` on dark `sheet` | 6.96 | AAA body |
| dark `textSecondary` on dark `sheetElevated` | 5.71 | AAA body |
| dark `navActive` on dark `sheet` | 9.59 | AAA body |
| dark `navActive` on dark `sheetElevated` | 7.86 | AAA body |
| `navInactive` at 85% on light glass over `sheet` | 3.40 | passes 3:1 UI icon, the composite pane |
| `navActive` on light glass over `sheet` | 5.38 | AAA body |
| dark `navInactive` at 90% on dark glass over dark `sheet` | 5.31 | passes 3:1 UI icon, the composite pane |
| dark `navActive` on dark glass over dark `sheet` | 8.56 | AAA body |
| `navActive` on `navActiveFill` over light glass | 4.54 | passes 4.5:1, the active slot indicator |
| dark `navActive` on dark `navActiveFill` over dark glass | 5.53 | passes 4.5:1, the active slot indicator |
| dark `inputBorder` on dark `sheet` / `sheetElevated` | 6.96 / 5.71 | passes 3:1 input boundary |
| dark `incomePositive` on dark `sheet` / `sheetElevated` | 10.25 / 8.40 | AAA body |
| dark `expenseNegative` on dark `sheet` / `sheetElevated` | 6.45 / 5.29 | AAA body |
| dark `snackbarText` on dark `sheetElevated` | 13.98 | AAA |
| dark `snackbarAction` on dark `sheetElevated` | 7.86 | AAA body |
| dark `sheetElevated` on dark `sheet` | **1.22** | **FAILS** 3:1 — accepted, same class as the light cards exception below, with a black-based shadow |
| `inputBorder` on `sheet` / `sheetElevated` | 4.55 / 4.76 | passes 3:1 input boundary |
| `incomePositive` on `sheet` | 4.79 | AA body |
| `incomePositive` on `sheetElevated` | 5.02 | AAA body |
| `expenseNegative` on `sheet` | 6.18 | AAA body |
| `expenseNegative` on `sheetElevated` | 6.47 | AAA body |
| `textOnBrandSecondary` ramp end on `sheetElevated` | 9.48 | AAA body |
| `snackbarText` on `snackbarBackground` | 17.85 | AAA |
| `snackbarAction` on `snackbarBackground` | 9.59 | AAA body |
| `sheetElevated` on `sheet` | **1.05** | **FAILS** 3:1 — accepted, see below |
| `hairline` on `sheet` (divider) | **1.18** | fails — exempt, see below |
| `brand` on `snackbarBackground` | **3.26** | **FAILS** body — the snackbar action uses `brandBackground`, not `brand` |
| white on `brandGradientBottom` | **1.86** | **FAILS** — nothing white sits on the gradient; the avatar ring and header text are near-black |

**Accepted exception: the cards.** `[DECISION]` `sheetElevated` on `sheet` is 1.05:1, below the 3:1
of WCAG 1.4.11. Cards and Home tiles are separated by a thin shadow (`AppColors.cardShadow`)
instead of a border, chosen over a 1 px `#CBD5E1` border because a border redraws every card as an
outlined chip while a shadow keeps the flat fill. A control with an icon and a text label inside
it is a weaker case than a bare boundary, because the label and the icon are what identify the
card, and the shadow is what stops it melting into the sheet.

**`hairline` at 1.18:1** is intentional and is not a contrast failure — WCAG non-text contrast
exempts pure dividers that are not the only thing conveying grouping. Every divider in this app
sits between two items that are also separated by spacing. `hairline` must never be an input
border: `inputBorder` exists for that at 4.55:1.

The snackbar stays dark (`#0F172A`, white text) on purpose so it stands out against light
content. `brand` as its action colour measured 3.26:1 and fails body text, so the action uses
`brandBackground` at 9.59:1 instead.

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
| `amountHero` | 44 | 700 | The one focal point of the Home brand half: "Sisa Uang" |
| `amountSubtitle` | 24 | 700 | The Home pair of totals, `amountLarge` beside it would not fit |
| `amountLarge` | 20 | 700 | Summary card totals, detail screen amount, the form's amount field, the PIN keypad, Dompet's balance, Laporan's total |
| `amountMedium` | 15 | 700 | Amount in a list row, `amountMedium` is 700 not 500 so it holds up against `bodyLarge` next to it |
| `caption` | 11 | 400 | App version, disclaimers, "Tanpa Kategori", "Tanpa dompet" |

`amountHero` exists because 20 dp is a figure beside other figures, and "Sisa Uang" is the one
number the Home screen is about. It is the only style in this table set above 26 dp, and it is used
exactly once in the app. `incomeOnBrand` (5.22:1) and `expenseOnBrand` (5.38:1) clear the 3:1 that
44 dp large text needs against `brandGradientBottom`, the darkest end it can sit on.

`amountSubtitle` is its own size rather than a wider `amountLarge`, because the Home pair has
176.5 dp per column: 20 dp fills 132 dp, 24 dp fills 158 dp, and 28 dp would need 185 dp and be
shrunk by its own `FittedBox`. `amountLarge` stays at 20 for its five other callers, the narrowest
of which is the Riwayat summary card at 160.5 dp per column. Do not merge the two.

**Hierarchy on the brand half is by size, not by contrast.** The labels sit at `textOnBrandPrimary`
12.07:1 and the amounts at 5.22 to 5.38:1, so the smaller text is the higher-contrast one. That is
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
const radiusSheetTop    = 32.0;  // sheet top corners
const radiusCard        = 16.0;  // summary card, list rows, forms
const radiusPill        = 999.0; // badges, chips, avatar, segmented track/thumb
```

Horizontal screen padding is `spacingLg` (20) on every screen, without exception. Nothing
overrides it.

**Elevation: two shadows.** `[DECISION]` Cards and Home tiles carry `AppColors.cardShadow`, a thin
`#0F172A`-at-8% shadow, blur 8, offset (0, 2). On the dark theme separation came from colour
contrast alone; on the light theme `sheetElevated` on `sheet` is 1.05:1, which is not a surface
edge, so the shadow is what stops a card melting into the sheet. The floating nav pill carries
`AppColors.navShadow` — `#0F172A` at 20%, blur 24, offset (0, 10), dark `#000000` at 65% — a
deeper lift because the pill crosses live content it must read above, not a static sheet. Nothing
else has a shadow: headers, rows, dialogs, and sheets stay flat, and no shadow is invented beyond
these two tokens.

**The nav pill is glass.** `[DECISION]` It is the one surface that departs from the flat rule:
`AppColors.navGlass` (white at 70%, dark `#1E293B` at 60%) over a `BackdropFilter` blur of
`navGlassBlur` (20), so content scrolling under it is frosted rather than hidden. There is no
border; the blur and `navShadow` are what separate it from the sheet, which is why the shadow is
deeper than the card token. Contrast is measured against the pane composited over `sheet`, not
against a solid fill — see §2.1.

### 2.4 Grid and layout

- Home tile grid: 2 columns × 2 rows, `spacingMd` gutter, aspect ratio 1:0.85.
- Bottom nav: four icon slots in a floating glass pill (`navGlass` + `navGlassBlur`), 64 dp tall,
  `screenPadding` side margins and `spacingSm` from the bottom inset. It overlays the screen in a
  `Stack`; a screen reserves `navBarClearance` at its bottom instead of the bar consuming layout
  height.
- Minimum touch target 48 dp, including the Home tiles and every swipe action.
- List rows are 64 dp minimum so the amount column has room at `amountMedium`.

---

## 3. Category colour and icon

### 3.1 The pattern changed twice, and here is why

The brief specified a solid category-coloured tile with a white icon. Measured, that fails for
six of eight categories (the original audit table is kept below for the record). The dark theme
adopted a tinted pattern: the icon takes the category colour over that colour at 18% opacity.
The light theme keeps the 18% tile over `sheetElevated` but darkens the icon: the raw colours
were built for a dark tile and several fall below 4.5:1 on near-white.

**Current pattern:** `CategoryStyle.ink` is the icon and chart-segment colour, derived by reducing
HSL lightness until the contrast against `tiledBackground` clears 4.5:1 (`computeLuminance`, not
eyeballed). The stored colour and the DB values never change, so there is no migration. The
swatch row in the category form still shows the raw stored colours, with a check icon marking the
selection rather than a colour ring alone.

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

**Adopted tile:** the tile background is the category colour at 18% opacity over
`sheetElevated`, and the icon takes `ink`. All eight clear 4.5:1; the exact ratios are asserted in
`test/category_style_test.dart`, which also pins the stored colours and the `color == 0`
fallback to `uncategorisedStyle`.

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

The dark-theme ratios for the same tiles (5.84 down to 4.04) no longer apply; the light-theme
ratios live in the test, computed, not copied.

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
| `SheetBody` | `lib/widgets/sheet_body.dart` | `ClipRRect` with `radiusSheetTop` on the top corners only, `sheet` background, fills below the brand header. Takes the header height as a parameter rather than measuring it. |
| `CategoryTile` | `lib/widgets/category_tile.dart` | Home grid, on the sheet. `sheetElevated` fill with `cardShadow` — the fill alone is 1.05:1 and is not an edge; see §2.1. Icon chip is `CategoryStyle.tiledBackground` with the glyph in `CategoryStyle.ink`, so the icon-on-chip pair always clears 4.5:1; see §5.3. Label bottom-left at `titleLarge` in `textPrimary`. It must not import `features/`. |
| `MonthlySummaryCard` | `lib/widgets/monthly_summary_card.dart` | Inside the sheet on Riwayat. `sheetElevated` background with `cardShadow`, `radiusCard`. Period label, then total expense and total income side by side at `amountLarge`, then a net-change line. The brief called for decorative chart artwork behind the content; keep it at under 6% opacity or drop it. Home does **not** use this one: its summary sits on the brand header, so it needs the brand tokens and no card behind it. See §5.3. |
| `TransactionListItem` | `lib/widgets/transaction_list_item.dart` | Leading 40 dp rounded square using the §3.1 pattern. Title `bodyLarge`, subtext `bodySmall` (category for an expense, wallet for an income — §5.4), trailing amount `amountMedium` with `+`/`−` prefix in the semantic colour. Sized for a swipe target. Feature-agnostic: the caller passes the subtitle, because which one it is depends on the row, not on the widget. |
| `ProfileHeader` | `lib/widgets/profile_header.dart` | Greeting, name, circular avatar top-right in the brand header, pencil beside it. Avatar is a colour chip with the first letter, not a photo. The chip carries a 2 dp `textOnBrandPrimary` ring: without it the chip has no edge on the gradient. |
| `QuickActionCard` | `lib/widgets/quick_action_card.dart` | Overlaps the brand/sheet seam via `Stack` plus `Transform.translate`. **Highest layout risk in the app — build and check this one on a device first.** |
| `SettingsMenuTile` | `lib/widgets/settings_menu_tile.dart` | Icon, label, optional chevron, optional leading dot. 56 dp. Takes an optional `trailing` widget for a row that owns a control instead of navigating; it wins over the chevron, which on a switch row would promise a destination the row does not have. |
| `ThemeChoiceSheet` | `lib/features/auth/presentation/theme_choice_sheet.dart` | Bottom sheet with the three theme options as radio rows: Otomatis, Terang, Gelap. Opened from the "Mode Tampilan" `SettingsMenuTile`, whose trailing slot shows the current choice. The write goes through `themeChoiceProvider`; only a write failure surfaces a snackbar, mirroring the name edit. |
| `AppBottomNavBar` | `lib/widgets/app_bottom_nav_bar.dart` | A floating glass pill of four labelless icon slots: `navGlass` fill over a `BackdropFilter` blur (`navGlassBlur`), `radiusPill`, `navShadow`, `screenPadding` side margins and `spacingSm` above the bottom inset. No border — the blur and the shadow separate it. It overlays content, and the margin around the pill lets a tap beside it fall through. Takes the active index and an `onTap`, plus explicit active/inactive colours. Each tab carries a filled/outline pair: the active slot sits in a `navActiveFill` pill (64×36) with the filled glyph at 28 dp in the full active colour, inactive slots show the outline glyph at 22 dp in the inactive colour at 85% light / 90% dark. The faded inactive colour must still hold 3:1 against the composited pane — it is a UI icon, not decoration. Exposes `navBarClearance(context)` so a screen knows how much room to reserve. |
| `SubRouteScaffold` | `lib/widgets/sub_route_scaffold.dart` | The floating bar over a screen pushed above `AppShell`. Paints the `sheet` backdrop the pushed route has no `Scaffold` for, then stacks the child under the bar. Holds `activeIndex: 0`, because a pushed screen is not a tab, and pops back to the shell on a tab tap so the shell keeps owning the tab state. |
| `SheetScreen` | `lib/widgets/sheet_screen.dart` | The brand header plus the sheet body every Mode B screen is built from. A screen passes either a `title` or a custom `header` with its `headerHeight`, and an optional `leading`. A `leading` centres the title, because a back arrow on the left would otherwise push a left-aligned title off centre. A tab passes no `leading` and keeps the title against the left edge next to its actions: there is no previous screen to return to, so a back arrow there would be a control that cannot do anything. |
| `SheetBackButton` | `lib/widgets/sheet_back_button.dart` | The header back affordance for a pushed `SheetScreen`. `arrow_back` in `textOnBrandPrimary` at the default 48 dp `IconButton` size, `maybePop` back to the shell, labelled `Kembali`. One widget rather than an `IconButton` written twice, because the glyph, the colour and the announced label have to agree between Dompet and Laporan. Modals use `Icons.close` instead — see §5.6. |
| `PeriodChip` | `lib/widgets/period_chip.dart` | Pill with a label and a caret, dropped into a `brandBackground` fill by the caller. Riwayat only, as a dropdown trigger. Home uses its own three-way `_PeriodSegments` instead — same filter, but the choice itself is on screen; see §5.3. |
| `FilterSheet` | `lib/features/transaction/presentation/filter_sheet.dart` | Category, type, and period. Returns a value; holds no state of its own beyond the open/close animation. |
| `SortSheet` | `lib/widgets/sort_sheet.dart` | Four options, single select. |
| `ConfirmDialog` | `lib/widgets/confirm_dialog.dart` | Title, body, cancel/destructive pair. The destructive colour is passed in because the dialog opens on both canvases — pass the colour in, do not read the ambient theme. Title and body carry explicit `textPrimary` for the same reason: `AlertDialog` wraps both in its own `DefaultTextStyle`, replacing rather than merging the ambient one, so a colourless style resolves to white on the white dialog. Every `AlertDialog` title and body in the app follows this — no bare `Text` in either slot. |
| `EmptyState` | `lib/widgets/empty_state.dart` | Icon, title, body, optional action. The body names the active filters when filters are on, and on Dompet the action is the create-wallet dialog. |
| `ErrorState` | `lib/widgets/error_state.dart` | Message plus a retry button. |
| `LoadingState` | `lib/widgets/loading_state.dart` | Centred progress indicator on the current canvas colour. |

All three take a `canvas` argument, `StateCanvas.sheet` by default. Home is the only screen on
brand; the sheet default exists so the other screens never pass it. The colour comes from the
argument and not from the ambient theme, the same rule `ConfirmDialog` follows — see §2.1. The
`accent` role flips with the canvas: on the sheet it is `brand` with white text, on brand it is
near-black with light teal text, because a brand button on the brand header is nothing at all.

---

## 5. Screen specs

### 5.1 Lock (Mode C)

```
[sheet background]
  Caqu wordmark, brand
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

The Android launch screen that runs before Flutter draws anything is the brand teal, so the handoff
has no flash. On API 31+ that is `android:windowSplashScreenBackground` in `LaunchTheme`; below 31 it
is `@drawable/launch_background`, the brand gradient in a layer-list. `NormalTheme` carries the same
solid colour because `?android:colorBackground` is white under `Theme.Light` and shows through the
gap between the splash being torn down and Flutter's first frame.

`values-night/styles.xml` was deleted in the retheme. Dark mode is a Flutter-level choice
(`ThemeMode` plus `AppPalette.dark`), not an Android night resource, so a night styles.xml would
have nothing to carry and would fight the in-app toggle.

The Dart token cannot be read from native XML, so `#2DD4BF` is duplicated in `res/values/colors.xml`
as `splash_background`, and the launch gradient in `drawable/splash_gradient.xml` (`#5EEAD4` to
`#2DD4BF`) repeats `brandGradientTop` and `brandGradientBottom`. Change one and you owe the other.
`ic_launcher_background` is `#2DD4BF` too: the launcher PNGs are teal (`#5DE9D3` top to `#2DD4BF`
bottom) with the `#0F172A` "C", matching the app.

The native splash shows the launcher foreground on the brand gradient; `_Splash` shows the same
gradient with `assets/images/logo_glyph.png` centred. Android 12+ requires an icon on the splash,
so the swap from the launcher foreground to the glyph cannot be removed in XML — if it ever reads
as a defect, it is `_Splash` that needs to change, not the themes.

### 5.3 Home (Mode A)

```
[brandGradientTop → brandGradientBottom, vertical]
  ┌ top slot, flush under the status bar ────────────────┐
  │ _PeriodSegments: Bulan Ini | Bulan Lalu | Semua      │ 48 dp, pill track + inset thumb
  └──────────────────────────────────────────────────────┘
                       ↕ Spacer
  "Sisa Uang"                                            bodyMedium, textOnBrandPrimary
  +/− Rp …                                              amountHero 44, incomeOnBrand / expenseOnBrand
                       ↕ Spacer
  ————————————————— hairline —————————————————
  Pengeluaran                    Pemasukan              bodyMedium + amountSubtitle 24
  (expenseOnBrand)               (incomeOnBrand)
[sheet, 32 px rounded top]  — the column stops navBarClearance above the screen bottom
  Grid 2x2, centred:
    CategoryTile(Pengeluaran)  CategoryTile(Pemasukan)
    CategoryTile(Dompet)       CategoryTile(Laporan)
AppBottomNavBar(Home active)  — floats on the reserved strip, not over the grid
```

**Each tile carries its own accent, and the icon is never the raw colour.** Pengeluaran is
`expenseNegative`, Pemasukan `incomePositive`, Dompet `categoryTransport` blue, Laporan
`categoryHiburan` purple — Dompet and Laporan used to share `textPrimary`, which left half
the grid flat grey. The chip is `CategoryStyle.tiledBackground` and the glyph is
`CategoryStyle.ink`, so the hue reads while the lightness is pushed until the pair clears
4.5:1 in both modes. The raw colours cannot do that on their own: light-blue-on-its-tint is
1.95:1 and light-purple 2.30:1 in the light mode, and the red/green pair drops to 2.16 and
2.52:1 in the dark one. Measured icon-on-chip after the adjustment:

| Tile | Light | Dark |
|---|---|---|
| Pengeluaran | 4.73 | 5.25 |
| Pemasukan | 5.24 | 5.26 |
| Dompet | 5.37 | 4.69 |
| Laporan | 5.29 | 4.84 |

**The brand half is three vertical slots, not one centred block.** The period control is flush to
the top, the net holds the middle, and the pair of totals sits at the bottom against the seam. Two
`Spacer`s do the distributing, which puts the middle slot at true centre only when the top and
bottom blocks are the same height; they are not (48 against 70), so on a 432 x 864 dp device the
net's label measures 22 dp above centre. `AppSpacing.md` below it keeps the pair off the seam.
Measured on `Pixel_3a_XL_API_35` under the dark theme: segments at y 100–220 px, the net label at
411–461, the pair at 838–970, brand ending at 995. Positions carry over; colours do not.

**The two halves are one `Expanded` each, so they are always equal height.** This is the whole
structure of the screen: a summary above, the four actions below, split 50:50. The grid is 302 dp
tall by aspect ratio, which on a short screen is more than half the screen, so the sheet half is a
scroll view with a `minHeight` of the viewport — centred when it fits, scrollable when it does not.
The brand half carries 194 dp of fixed content inside the 308 dp the insets leave it, so its two
`Spacer`s have roughly 57 dp each and it cannot overrun.

**[DECISION] Home is the one screen that reserves the nav pill instead of scrolling under it.** The
whole column carries `navBarClearance` as bottom padding, so both halves are measured from
`screen − navBarClearance` and the seam and the grid stop at the pill's top edge. The bar elsewhere
floats over content, but a centred 2×2 grid cannot read as scrollable behind a bar: the bottom row
slid under the pill once the bar stopped pushing the layout, worst on short (16:9) screens and
systems with a tall bottom inset. Reserving puts the geometry back to what the old pushed bar gave,
and the strip below the seam is `sheet`, so the reserve is invisible. A grid still taller than the
reduced half scrolls, but its viewport now ends at the pill, so no row can be covered.

**The period is a control here, not a label.** Before the segments the summary was a dead end: the
only way to change the period was to leave for Riwayat, so the one number the brand half exists to
show could not be asked a different question. `_PeriodSegments` writes the shared filter, so
Riwayat and Laporan follow it — one period, one truth. It is segmented rather than a `PeriodChip`
dropdown because with three named options a menu is a detour. The control is a `radiusPill` track
(`segmentTrackOnBrand`, white at 12%) holding a `radiusPill` thumb inset by `spacingXs`, the same
shape as the nav pill's active indicator: the chosen state is a rounded thumb that sits inside its
track, never a full-width bar with square corners. The selected segment is the only near-black
thing on the brand half, so the current period is readable without a label above it, and the three
named periods need no label of their own. A custom range from the date picker has no segment to
light up, so the text label comes back for that case alone; a control with nothing selected and no
explanation reads as broken.

The summary has no card behind it. Mode A's rule is that content floats directly on the canvas, and
a filled panel on a gradient is the one thing that would flatten the header. It fails to
`ErrorState(canvas: brand)` and not to zeros: a zero that quietly means "the read failed" is the
one number someone checking their spending cannot afford to be wrong about. The segments stay live
through loading and error, because choosing a period is a valid action in both.

**No chart on this header, and that is measured rather than taste.** A donut of expense per
category cannot be drawn on brand: the eight category colours measure 1.01:1 to 1.88:1 raw on the
gradient — the arcs would not render, which is why chart segments use `ink`. They also cannot hold
8 segments on any canvas, because 12 of the 28 raw pairs sit below 1.3:1 against each other
(`Belanja`/`Pendidikan` 1.05, `Hiburan`/`Lainnya` 1.05) and adjacent arcs touch. `Laporan` answers
this question with bars for exactly that reason; see §5.8. A two-segment income/expense ring fails
too: `incomeOnBrand` and `expenseOnBrand` are close against each other by design.

The tile accents are the sheet pair. The `OnBrand` variants are dark figures built for the
gradient and have no business on a tile that sits on the sheet. The tiles carry `cardShadow` —
see §2.1.

`AppShell` owns the nav bar and overlays it on the IndexedStack, so the tab bodies run the full
height behind it. The bar is a floating glass pill (`navGlass` + `BackdropFilter` + `navShadow`),
not a strip on `scaffoldBackgroundColor`: it frosts and reads above content wherever it is
scrolled, so its fill does not depend on the screen. Every tab reserves `navBarClearance` at its
bottom so the last row, the FAB, or a pinned control clears the pill — Riwayat, Kategori, Profile,
Dompet and Laporan by padding their content, and Home by reserving a strip below the whole column
so its centred grid never slides under the pill (see §5.3). The brand is a header here, not the
bar's canvas.

### 5.4 Riwayat (Mode B)

```
[brand header: "Riwayat", filter icon, sort icon]
[sheet]
  PeriodChip ("Bulan Ini ▾")
  MonthlySummaryCard
  TransactionListItem, grouped by date with a bodySmall date heading
  FAB (add)
  AppBottomNavBar(Riwayat active, sheet colours)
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
`bodySmall` in `textSecondary`, line total right-aligned at `bodyMedium`, and the same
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
balance in `navInactive` — rather than hidden, so the balance column reads as the reason.
Each row carries its balance as a subtitle (`bodySmall`, `textSecondary`, signed by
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
graphic rather than text, so it only needs 3:1, and both pairings clear it on the sheet.

The arrow's colour follows the segment state. Unselected it is `expenseNegative` /
`incomePositive` (4.79:1 and 6.18:1 on the sheet); selected, on the `brand` fill, both arrow and
label are `onBrand` white (5.47:1), because the direction colours are dark figures that vanish on
a dark fill. Disabled, when the form is editing a stored row, both arrow and label fall to
`navInactive` — the control is not merely non-interactive there, the state is a recorded fact.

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
[brand header: back icon at the left, "Dompet" centred]
[sheet]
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
[brand header: back icon at the left, "Laporan" centred]
[sheet]
  direction segmented control: [Pengeluaran] [Pemasukan]
  row: custom-range dates (left) + "Pilih tanggal" trigger (right)
  PriorityLink: "Prioritas Hemat" / "Lihat kategori yang perlu dihemat"  ->  §5.8.1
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
same segmented control — a `radiusPill` `segmentTrack` track holding an inset `radiusPill` thumb,
matching Home's period control and the nav pill's active indicator — so the screen speaks one
vocabulary; the order is what then when.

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

The ring is the screen's one entrance animation: it sweeps in clockwise from twelve o'clock over
600 ms with an ease-out, replaying whenever the breakdown data changes and rendering instantly
when the platform asks for reduced motion. `MOTION 1` means one quiet reveal, not a sequence.

A wallet has no stored colour (see §3.1 for categories, which do). The Pemasukan ring and bars
therefore use one hue stepped by rank: the largest wallet is full `brand` and each smaller one
steps toward deep teal `textOnBrandSecondary`. That is a sequential encoding, honest for an
ordered list, and it keeps the report on one accent instead of inventing a palette for a table
that has none. The ramp darkens rather than lightens: a step toward the sheet would fall below
3:1.

### 5.8.1 Prioritas Hemat (Mode B)

Dial: ENERGY 1 / RHYTHM 1 / MOTION 1, the same quiet sheet as Laporan. Pushed from the
`PriorityLink` on Laporan, with the back arrow returning to Laporan.

```
[brand header: back icon at the left, "Prioritas Hemat" centred]
[sheet]
  fixed row: <  Oktober 2026  >       next disabled on the current month
  scroll:
    summary card: "Total pengeluaran bulan ini", amount, "N kategori diurutkan",
                  previous-month total or "Belum ada data bulan lalu..."
    "Urutan prioritas"
      "Paling atas berarti paling perlu diperhatikan."
      rank badge | tinted category icon | name / "Rp … • N transaksi"
    "Cara menghitung" collapsible:
      four plain-language factors with their weight %
      necessity note
      "Angka 0–1…" explanation
      "Rincian angka per kategori"
        phone: one card per category with raw and 0–1 values
        wide: Kategori | Porsi | Kenaikan | Frekuensi | Kebutuhan | Skor
```

**No `SubRouteScaffold` here.** Laporan is a pushed `SheetScreen` and its `SubRouteScaffold` keeps
the floating nav visible; Priority is pushed one level deeper, so its route covers that bar.
Adding another would be duplicated chrome. The back arrow is the one way out, and it returns to
Laporan with its direction and period intact; the scroll view ends on the bottom safe inset rather
than reserving a nav bar that is not there.

The month selector is outside the `ListView`, so it stays live while the ranking and the details
scroll under it. Its right arrow is disabled at the current month: a future month has no expense,
and an empty ranking for a month that has not happened is noise rather than information.

**The ranking comes first; the method is one tap away.** The summary answers "how much", then the
ranked rows answer "where to start", and only then does "Cara menghitung" expose the four factors,
their weights, and the numbers behind the order. The first screen uses plain labels — "Porsi
pengeluaran", "Kenaikan dari bulan lalu", "Frekuensi transaksi", "Tingkat kebutuhan" — with no C1–C4
codes and no method name. The academic vocabulary stays in the report, not in the app.

**Scores are explained, not left bare.** A ranking row carries the rank, category, amount, and
frequency; the four-decimal score lives in the per-category detail. The detail opens with a
sentence that says what the scale means: values 0–1 compare a category with the highest value on
that factor, and the final score closer to 1 means a higher priority. Keeping the exact score out
of the row is what lets the ranking be read at a glance without asking the user to interpret
`0,8521` first.

**No horizontal table on phones.** The full table is 668 dp wide, while the test phone is 393 dp.
Under 680 dp of content width the detail switches to one card per category: name and score, then
Porsi, Kenaikan, Frekuensi, and Kebutuhan with the raw value followed by the 0–1 value. At 680 dp
and above the table returns, but without a horizontal scroll view. The rank order and the method
are identical on both layouts.

The ranking row uses the same tinted category icon and `ink` rule as every other category surface
(§3.1); "Tanpa Kategori" uses `uncategorisedStyle`. Rank 1 sits in a `focusBorder` circle, the rest
in `segmentTrack`: the winner is marked, but the list does not turn into a podium.

### 5.9 Profile (Mode B)

```
[brand header: ProfileHeader, profileHeaderHeight]
[sheet, QuickActionCards straddling the seam]
  QuickActionCard(Kategori) | QuickActionCard(Dompet) | QuickActionCard(Bantuan)
  SettingsMenuTile("Kunci Aplikasi", trailing: Switch)
  SettingsMenuTile("Ganti PIN")            <- only while the lock is on
  SettingsMenuTile("Mode Tampilan", trailing: current choice label)
  SettingsMenuTile("Hapus Semua Data")
  SettingsMenuTile("Tentang Caqu")
  SettingsMenuTile("Biodata Pengembang")
  Spacer
  caption: app version
  AppBottomNavBar(Profile active)
```

The three cards are a `Stack` sibling of the `SheetScreen`, not children of the `SheetBody`: the
sheet clips to its rounded corners, so a card placed inside it cannot cross the seam. They sit
`quickActionCardsAboveSeam` above the seam in a `quickActionRowHeight` band, and the sheet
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
Form: name field, an 8-swatch colour row, a 40-icon grid, a 1–5 necessity selector, then save. The
selected colour and icon preview live at the top so the choice is visible while picking. The
necessity row shows the label ("Tidak dibutuhkan" … "Sangat dibutuhkan") and a sentence that C4 is
a cost criterion, so the direction is not left to guesswork.

### 5.11 Profile actions (T23)

```
Kunci Aplikasi  -> Switch; off -> confirmDialog, on -> CreatePinScreen
Ganti PIN       -> ChangePinScreen        (Mode C, PinScreenShell; only while on)
Hapus Semua Data -> AlertDialog            (sheet canvas, destructive; PIN field only while on)
Tentang Caqu     -> bottom sheet           (sheetElevated)
Biodata Pengembang -> DeveloperProfileScreen (Mode B, pushed)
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

"Biodata Pengembang" is the one row that leaves the sheet for a full screen: a pushed
`SheetScreen` with `SheetBackButton`, holding a two-column grid of member cards. Each card is a
4:5 photo over the NIM in `caption`/`textSecondary` and the name in `bodyMedium`/`textPrimary`,
centred and capped at two lines. A missing photo file falls back to the member's initial on
`sheetElevated`, so the screen is never a row of broken-image boxes.

### 5.12 Loading, empty, and error (T24)

Every list branches on `AsyncValue.when` and reads nothing through `.value`. A `.value` read with
a `??` fallback is the same bug wearing a hat: it renders a definite answer for a value that has
not arrived. The three shared widgets carry the states, and the per-screen notes are only what
the shared widgets do not already say.

| Screen | Loading | Empty | Error |
|---|---|---|---|
| Home summary | 24 dp bars in both slots, segments stay live | — | `ErrorState` brand, retry invalidates `monthlySummaryProvider` |
| Riwayat list | 5 row skeletons | `EmptyState` from `emptyListCopy` | `ErrorState`, retry invalidates `transactionListProvider` |
| Riwayat summary | 160 dp block | — | one quiet line, retry invalidates `monthlySummaryProvider` |
| Riwayat filter sheet | 3 pill skeletons | `Semua` chip alone | one line, retry invalidates `categoryListProvider` |
| Transaction form category | 14 dp spinner, no chevron | "Belum ada kategori" | "Gagal dimuat, ketuk untuk coba lagi" |
| Category picker sheet | — | sentence explaining where to make one | — |
| Prioritas Hemat | `LoadingState` "Menyusun urutan..." | `EmptyState` "Belum ada pengeluaran", month-aware body with "Pilih bulan lain atau catat pengeluaran dulu." | `ErrorState` "Urutan belum bisa dihitung.", retry invalidates `priorityDataProvider` |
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

Historical record of the dark + peach build. Token values and pixel positions below describe that
build, not the current light + teal theme; they are kept because the incidents (a global fill
leaking into the search bar, pushed routes missing their nav bar) are about process, not palette.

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
