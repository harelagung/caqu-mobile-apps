# F01 — Home screen rework: card-in-card tiles, search order, remove home indicator

**Depends on:** none (independent visual fix, no data/model changes)
**Gate:** `flutter analyze` clean, `flutter test` green, `flutter build apk --debug` succeeds, then the manual device check in "Done when" below

## Context

Three requests from Harel, compared against the reference screenshot and the current authoritative
`docs/DESIGN.md`:

1. Home's 4 grid tiles should carry a nested inner "card" around the icon, matching the reference's
   look (an inset rounded frame around the illustration, not a bare icon floating in the tile).
2. The search bar should sit **below** the grid, not above it.
3. The white horizontal pill under the bottom nav icons should be removed.

On (2): the current `docs/DESIGN.md` §5.3 documents Search → Grid → Recent as the deliberate,
already-built order — this is not a bug, it's a prior decision. This fix **reverses that decision**
on Harel's explicit instruction. Flagging it so whoever implements this doesn't "fix" it back later
thinking the current doc is still correct.

On (3): `HomeIndicatorBar` is a shared widget instantiated in exactly two places
(`AppShell`, `SubRouteScaffold`), which together back all five screens that show a bottom nav —
Home, Riwayat, Profile, Dompet, Laporan. **This is not a Home-only change.** Removing it touches
every one of those five screens' rendered output, even though the request came up while discussing
Home.

---

## 1. Reorder Home body: Grid → Search → Recent

**File:** `lib/features/transaction/presentation/home_screen.dart`

- Current order (build method, roughly lines 71–158): `TransactionSearchBar`, then the 2×2
  `GridView` of `CategoryTile`s, then the "Transaksi Terbaru" label + `RecentTransactionTile` list.
- Target order: `GridView` first, then `TransactionSearchBar`, then "Transaksi Terbaru" +
  `RecentTransactionTile` list — unchanged in content, only position moves.
- This is a **reorder only**. Do not change either widget's props, the search submit behaviour
  (`_submitSearch`), or the recent-transactions content/semantics — those are separate, already-made
  decisions and out of scope here.

---

## 2. `CategoryTile`: nested inner card around the icon

**File:** `lib/widgets/category_tile.dart`

- Current: the `Icon` sits directly inside the tile's own padding — one layer, no inner container.
- Target (this is my reading of "4 card di dalam card lagi" against the reference — confirm on
  device before locking exact numbers): wrap the icon in its own smaller rounded-square container —
  an inner card inset within the outer tile — reproducing the reference's "image in an inset frame"
  depth instead of a flat floating icon.
- Suggested starting values (adjust to taste, these are not measured from a source file):
  - Inner card size: ~44×44 dp
  - Inner card radius: ~14 dp
  - Inner card background: the tile's existing `accent` colour at ~16% opacity (a tint, not solid) —
    reuse the `accent` parameter already passed into `CategoryTile`, don't add a second colour input
  - Icon: unchanged size/colour, now centered inside the inner card instead of sitting bare
  - Inner card position: top-left of the tile, where the icon currently sits
- `[Guessing]` — flag this to Harel explicitly once built: this is a best-effort translation, not a
  pixel-measured spec. Check proportions on a real device before treating the numbers as final.

---

## 3. Remove the white home-indicator bar, app-wide

**Files:**

- `lib/widgets/app_shell.dart` — remove the `const HomeIndicatorBar(),` line
- `lib/widgets/sub_route_scaffold.dart` — remove the `const HomeIndicatorBar(),` line
- `lib/widgets/home_indicator_bar.dart` — delete the file entirely. Confirmed zero references remain
  once the two lines above are removed (`grep -rn "HomeIndicatorBar" lib/` currently returns exactly
  these two call sites plus the widget's own file — nothing else).
- `lib/design/app_spacing.dart` — remove `AppSizes.homeIndicatorHeight`. Its only use was inside the
  widget being deleted.
- `lib/design/app_colors.dart` — remove `AppColors.homeIndicatorBar`. Same — single remaining use was
  inside the deleted widget.

Run `flutter analyze` after the deletions to catch any orphaned import.

---

## Do NOT touch yet — wait for Harel's confirmation

Implement sections 1–3 above, build the debug APK, and let Harel check it on a device first. Only
**after** Harel explicitly confirms the result is OK should the following be edited. Don't update them
speculatively before that — the exact inner-card numbers from §2 may still change during review, and
editing the docs first would describe something that isn't final yet.

### `docs/DESIGN.md`

- **§2.4** ("Grid and layout", ~line 187): remove "plus a 5 dp home indicator pill" from the
  bottom-nav description line.
- **§4 Components table:**
  - `AppBottomNavBar` row (~line 259): remove "plus the home indicator" from its description.
  - `SubRouteScaffold` row (~line 260): remove "and the home indicator" from its description.
  - Expand the `CategoryTile` row to document the new nested inner-card treatment from §2 above.
- **§5.3 Home** (~lines 298–316): rewrite the ASCII block to the new order (Grid → Search →
  "Transaksi Terbaru" + Recent), and delete the trailing `HomeIndicatorBar` line.
- **§5.4 Riwayat** (~lines 318–332): delete the trailing `HomeIndicatorBar` line.
- **§5.7 Dompet / §5.8 Laporan:** these blocks don't currently list `HomeIndicatorBar` at all — a
  pre-existing gap in the doc, not something this fix creates. No edit strictly required, but worth
  a one-line note that `SubRouteScaffold` no longer renders one, for whoever reads this next.

### `PROGRESS.md`

- Add one dated log entry, matching the existing T-log style: what changed, why, and the file list
  from sections 1–3.
- Update the "Before the demo" checklist — `04-home.png`, `05-riwayat.png`, `15-dompet.png`,
  `16-laporan.png`, and `17-profil.png` all need re-recording again: the indicator bar is gone from
  all five, and Home is additionally reordered and re-styled.

### Leave untouched

- `referensi-design/referensi-design.md` — a provenance record of the original screenshot analysis.
  It documents what the reference looked like at the time, not the living spec. Don't edit it to
  match this fix.
- `docs/tasks/T11.md`, `docs/tasks/T15.md` — closed historical task logs, true when they were
  written. Rewriting them to reflect this fix would falsify the build history. A forward pointer
  ("home indicator later removed, see F01") is optional, not required.

---

## Done when

- [ ] Home renders Grid → Search → "Transaksi Terbaru", top to bottom
- [ ] Each `CategoryTile` shows its icon inside an inset rounded inner card, not floating bare on the tile
- [ ] No white pill is visible under the bottom nav on any of the five screens: Home, Riwayat, Profile, Dompet, Laporan
- [ ] `home_indicator_bar.dart` deleted; `grep -rn "HomeIndicatorBar" lib/` returns nothing
- [ ] `AppSizes.homeIndicatorHeight` and `AppColors.homeIndicatorBar` removed, no orphaned references
- [ ] `flutter analyze` clean, `flutter test` green, `flutter build apk --debug` succeeds
- [ ] APK installed and all five affected screens opened on a device
- [ ] Harel has reviewed the on-device result and confirmed it's OK
- [ ] Only after that confirmation: `docs/DESIGN.md` and `PROGRESS.md` updated per the list above
