abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const tile = 20.0;
  static const sheetTop = 32.0;
  static const card = 16.0;
  static const pill = 999.0;
}

abstract final class AppSizes {
  static const screenPadding = AppSpacing.lg;
  static const minTouchTarget = 48.0;
  static const homeTileAspectRatio = 1 / 0.85;
  static const bottomNavBarHeight = 64.0;
  static const navBarMargin = AppSpacing.sm;
  static const navGlassBlur = 20.0;
  static const navActiveIndicatorWidth = 64.0;
  static const navActiveIndicatorHeight = 36.0;
  static const categoryIconTile = 40.0;
  static const listRowMinHeight = 64.0;
  static const menuRowHeight = 56.0;
  static const categoryIconPickerTile = 52.0;
  static const colorSwatchSize = 40.0;
  static const headerBarHeight = 56.0;
  static const profileHeaderHeight = 96.0;
  static const quickActionRowHeight = 88.0;

  /// How much of the quick action row sits above the brand/sheet seam. The rest hangs into the
  /// dark sheet, which is what makes the cards read as crossing it. At 28 the band reached the
  /// name line at the bottom of the header and covered it; 16 clears the text with a few dp to
  /// spare and still crosses the seam.
  static const quickActionCardsAboveSeam = 16.0;
}
