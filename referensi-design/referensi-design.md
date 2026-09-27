# DESIGN.md — Caqu (Catatan Keuangan) UI

> App: **Caqu** — personal finance / expense-tracking app.
> Visual system reverse-engineered from a ride-hailing reference screenshot; screen semantics remapped to finance domain per product decisions below.
> Target: Flutter (Material 3 base, heavily overridden with custom theme).
> `[Certain]` = directly observable from the reference screenshot. `[Guessing]` = visual estimate, verify before pixel-locking. `[Decision]` = confirmed by Harel for Caqu specifically (not from the reference).

---

## 0. Product Decisions (confirmed)

| Question | Decision |
|---|---|
| Home grid (4 categories) | **Pengeluaran / Pemasukan / Dompet / Laporan** |
| Multi-account/wallet | Not decided — build v1 simple (single balance), but structure `Dompet` screen as a list so adding accounts later doesn't require re-architecture |
| White search bar (Home) | Maps to **search transaksi/catatan**, not location search |

⚠️ Engineering note: the recent-item list directly below the search bar (§3.3) is **search history**, not transaction history — the full transaction list lives on the Riwayat screen (§4.2). Don't merge these two lists; they serve different purposes and duplicating content here defeats the point of a dedicated Riwayat screen.

---

## 1. Design Concept

**Pattern name:** *Split Canvas* — two background modes used across the app, never mixed on one screen.

| Mode | Used on | Structure |
|---|---|---|
| **A — Solid Peach Canvas** | Home | Entire screen background is the peach/orange surface. Content (grid cards, search bar, list) floats directly on it. No dark sheet. |
| **B — Header + Dark Sheet** | Riwayat, Profile | Top ~18–22% of screen is peach (status bar + page title + optional profile row). Below it, a single large dark rounded-top "sheet" container fills the rest of the screen and holds all content (list items, menu rows). |

Rule for engineers: every new screen must declare which mode it uses before building.

---

## 2. Design Tokens

### 2.1 Color

```yaml
# Surfaces
peachBackground:      "#F3A968"   # [Guessing] warm peach/orange, slight top-light gradient
peachBackgroundGrad:   linear-gradient(#F7BE87 -> #EF9A56)  # [Guessing]
darkSheet:             "#161616"  # [Guessing]
darkSheetElevated:     "#1F1F1F" # [Guessing] card bg inside the dark sheet
searchBarSurface:      "#FFFFFF" # [Certain]

# Text
textOnDarkPrimary:     "#FFFFFF" # [Certain]
textOnDarkSecondary:   "#9C9C9C" # [Guessing]
textOnPeachPrimary:    "#1A1A1A" # [Certain]
textOnPeachSecondary:  "#3D3D3D" # [Guessing]

# Semantic (finance-specific — new, not from reference)
incomePositive:        "#3DD16A" # [Decision] green, amounts +Rp
expenseNegative:       "#FF5C5C" # [Decision] red/warm, amounts -Rp — on dark bg only; on peach use a darker variant for contrast
neutralAmount:         "#FFFFFF" # transfers/neutral entries

# Nav / Icons
navActiveOnPeach:      "#1A1A1A"
navInactiveOnPeach:    "#8A6A4F" # [Guessing]
navActiveOnDark:       "#FFFFFF"
navInactiveOnDark:     "#6E6E6E" # [Guessing]
homeIndicatorBar:      "#FFFFFF"
```

### 2.2 Typography

`[Guessing]` geometric sans (Inter/Sora recommended via `google_fonts`).

| Style | Size | Weight | Usage |
|---|---|---|---|
| `displayHeading` | 26sp | 700 | "Riwayat", "Hi there 👋" |
| `titleLarge` | 18sp | 600 | Grid labels: "Pengeluaran", "Pemasukan", "Dompet", "Laporan" |
| `titleMedium` | 16sp | 600 | Quick action / menu labels |
| `bodyLarge` | 15sp | 500 | Transaction description / merchant name |
| `bodyMedium` | 14sp | 400 | Category + date subtext |
| `bodySmall` | 12sp | 400 | Timestamps, status text |
| `amountLarge` | 20sp | 700 | Big nominal in summary card |
| `amountMedium` | 15sp | 700 | Nominal in transaction list rows |
| `caption` | 11sp | 400 | App version, disclaimers |

### 2.3 Spacing & Radius

```yaml
spacing: { xs: 4, sm: 8, md: 16, lg: 20, xl: 24, xxl: 32 }

radius:
  serviceCard: 20        # Pengeluaran/Pemasukan/Dompet/Laporan tiles
  searchBar: 30
  darkSheetTopCorners: 32
  transactionCard: 16    # summary card + individual transaction cards
  avatarCircle: 999
  badgePill: 999

elevation: none across all surfaces — separation via color contrast only, no shadows
```

### 2.4 Grid & Layout

- Home grid: 2 columns × 2 rows, `md` gutter, ~45% screen width per tile.
- Screen horizontal padding: `lg` (20) on all screens.
- Bottom nav: 3 icons (Home / Riwayat / Profile), icon-only, evenly spaced.

---

## 3. Component Inventory

### 3.1 `CategoryTile` (Home grid — was `ServiceTile`)
- Aspect ~1:0.85, `radius.serviceCard`, dark background with a simple icon illustration (not photo — use flat icon/illustration since these are abstract categories, not physical services).
- Label bottom-left, bold, white, `titleLarge`.
- **Pengeluaran**: expense icon (down arrow / wallet-minus). **Pemasukan**: income icon (up arrow / wallet-plus). **Dompet**: wallet/card icon. **Laporan**: chart/report icon.
- No promo badge (dropped — no v1 equivalent).

### 3.2 `TransactionSearchBar` (was `SearchBar`)
- White pill, `radius.searchBar`, leading search icon, placeholder **"Cari transaksi..."**, trailing period-filter chip (e.g. **"Bulan Ini ▾"**) replacing the original "Now ▾" — lets user scope search to a time range.

### 3.3 `RecentSearchTile` (was `RecentLocationTile`)
- Sits directly on peach, no card bg.
- Leading: clock icon (history), muted.
- Title: the past search query or matched transaction description (`bodyLarge`).
- Subtitle: category + amount preview (`bodyMedium`, muted) — e.g. "Makanan • Rp 45.000".
- Trailing: small clock/history icon.
- **Scope reminder:** this is *recent searches*, capped short (2–3 items), not a transaction feed.

### 3.4 `DarkSheet` (Riwayat + Profile container)
- `ClipRRect` with `radius.darkSheetTopCorners` on top corners only, `darkSheet` bg, fills remaining viewport below the peach header.

### 3.5 `MonthlySummaryCard` (was `TripHistoryCard`)
- Sits inside `DarkSheet`, `darkSheetElevated` bg, `radius.transactionCard`.
- Decorative low-opacity background illustration: a simple line/bar chart shape (replaces the map art from the reference) — purely decorative, no live chart rendering needed for this card.
- Content: period label ("September 2026"), **Total Pengeluaran** (`amountLarge`, red-tinted) and **Total Pemasukan** (`amountLarge`, green-tinted) side by side, small net-change indicator below (e.g. "+Rp 1.200.000 dari bulan lalu").

### 3.6 `TransactionListItem` (was `TripHistoryListItem`)
- Leading: small rounded-square category icon, colored per category (e.g. food = orange, transport = blue, salary = green) — `[Decision]` pick a fixed category-color map, keep it consistent app-wide.
- Title: merchant/description (`bodyLarge`, white).
- Subtitle: category name + date/time (`bodySmall`, secondary).
- Trailing: amount (`amountMedium`) — green + prefix "+" for income, white/red + prefix "-" for expense.
- Trailing chevron optional (only if tapping opens a detail view).

### 3.7 `ProfileHeader`
- Unchanged from reference: greeting + name + circular avatar top-right.

### 3.8 `QuickActionCard` (Profile row — was Help/Wallet/Trips)
- Now: **Bantuan / Kategori / Anggaran** (Dompet excluded — already a Home-level destination, avoid duplicating).
- Same straddle-the-seam layout as original: top edge overlaps into the peach header via `Stack` + `Transform.translate`, this is the highest layout-risk element, build and test first.

### 3.9 `SettingsMenuTile` (Profile list — was Messages/Settings/Earn/Legal)
- **Notifikasi** (was Messages, keep unread dot)
- **Pengaturan** (was Settings)
- **Ekspor Data** (was "Earn by driving or delivering" — replaced with CSV/PDF export, a real feature with clear user value)
- **Legal** (unchanged — privacy policy / terms)

### 3.10 `BottomNavBar`
- Unchanged structure: Home / Riwayat / Profile, icon-only, active/inactive color per canvas (peach vs dark), home-indicator pill below.

---

## 4. Screen Specs

### 4.1 Home
```
[Peach Canvas]
  Row 1: CategoryTile("Pengeluaran") | CategoryTile("Pemasukan")
  Row 2: CategoryTile("Dompet")      | CategoryTile("Laporan")
  TransactionSearchBar("Cari transaksi...", filter:"Bulan Ini ▾")
  RecentSearchTile x2 (recent search queries only, not full history)
  --- flexible spacer ---
  BottomNavBar (Home active)
  HomeIndicatorBar
```

### 4.2 Riwayat (was Activity)
```
[Peach header]
  Title: "Riwayat" + clock icon
  (optional tab: "Bulan Ini" / period selector — confirm if needed, not blocking v1)
[DarkSheet]
  MonthlySummaryCard (Total Pengeluaran / Total Pemasukan / net change)
  TransactionListItem xN (full list, most recent first)
  BottomNavBar (Riwayat active)
  HomeIndicatorBar
```

### 4.3 Profile
```
[Peach header]
  ProfileHeader("Hi there 👋", name, avatar)
[DarkSheet, QuickActionCards straddle the seam]
  Row: QuickActionCard(Bantuan) | QuickActionCard(Kategori) | QuickActionCard(Anggaran)
  SettingsMenuTile("Notifikasi", hasDot: true)
  SettingsMenuTile("Pengaturan")
  SettingsMenuTile("Ekspor Data")
  SettingsMenuTile("Legal")
  --- flexible spacer ---
  Caption: app version
  BottomNavBar (Profile active)
  HomeIndicatorBar
```

### 4.4 Dompet (new — reached from Home grid, not in original reference)
```
[Peach header or DarkSheet — reuse Mode B]
  Balance summary (single total for v1)
  List: "Dompet Utama" (1 item for v1 — built as a ListView, not a fixed single-widget screen, so adding accounts later = adding list items, not restructuring)
  (v1: no "+ Tambah Dompet" button shown; keep the affordance stubbed in code but hidden behind a feature flag until multi-account is greenlit)
```

---

## 5. Flutter Implementation Notes

### 5.1 Folder structure
```
lib/
  design/
    app_colors.dart
    app_text_styles.dart
    app_spacing.dart
    app_theme.dart
  widgets/
    category_tile.dart
    transaction_search_bar.dart
    recent_search_tile.dart
    dark_sheet_container.dart
    monthly_summary_card.dart
    transaction_list_item.dart
    profile_header.dart
    quick_action_card.dart
    settings_menu_tile.dart
    app_bottom_nav_bar.dart
    home_indicator_bar.dart
  screens/
    home/home_screen.dart
    riwayat/riwayat_screen.dart
    profile/profile_screen.dart
    dompet/dompet_screen.dart
```

### 5.2 Theming approach
- Two canvases exist within the same session (peach vs dark) — model as `AppCanvasStyle`, not `ThemeData.brightness`. See §1.
- Build & visually test `QuickActionCard`'s seam-straddle (§3.8) before the rest of Profile — it's the highest-risk layout element vs. the reference.
- Category-color map (§3.6) should live in one place (`app_colors.dart` or a `CategoryStyle` enum), not hardcoded per-widget — you'll add categories later.

### 5.3 Data model implications (new, finance-specific)
- `Transaction`: amount, type (income/expense/transfer), category, date, description, walletId (nullable until multi-wallet ships).
- `Wallet`: id, name, balance — even with 1 hardcoded row in v1, model it as a real entity now so §4.4's "add later" plan is actually cheap.
- Monthly aggregation (for `MonthlySummaryCard`) should be a computed/derived value, not stored — avoid sync bugs between stored totals and transaction list.

### 5.4 Packages to consider
- `google_fonts`, `flutter_svg` (icons)
- `intl` — required for Rupiah formatting (`Rp 1.200.000`), don't hand-roll thousand separators
- `csv` or `pdf` package — for Ekspor Data (§3.9)

---

## 6. Open Questions / Assumptions Still Unconfirmed

1. `[Guessing]` Exact peach hex/gradient and font family — same as before, needs source file.
2. Whether Riwayat needs a period tab/selector (Bulan Ini / Bulan Lalu / Custom) or just shows a flat recent-first list.
3. Category-color map (§3.6) — needs an actual category list from you (Makanan, Transport, Gaji, etc.) before icons/colors can be finalized.
4. Whether "Ekspor Data" needs to be scoped to a date range or exports everything — affects UI (may need a bottom sheet/dialog, not just a menu tap-through).
