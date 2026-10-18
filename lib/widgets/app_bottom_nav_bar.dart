import 'dart:ui';

import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:flutter/material.dart';

/// How much vertical room a scrollable or pinned bottom edge needs to stay clear of the floating
/// bar. The bar overlays content, so a screen reserves this at its bottom instead of the bar
/// consuming layout height.
double navBarClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom +
    AppSizes.navBarMargin +
    AppSizes.bottomNavBarHeight;

/// A floating glass pill of four icon slots, sitting just above the bottom system inset.
///
/// It overlays the screen rather than sitting in its layout. `BackdropFilter` frosts what scrolls
/// under it, `navGlass` tints the pane and `navShadow` lifts it off the content; there is no
/// border, so the blur and the shadow are what separate it. Its side and bottom margins let a tap
/// beside the pill fall through to the content underneath.
///
/// Colours are parameters, not a theme read. The glass fill does not depend on the canvas, but
/// the glyph colours do, and passing them keeps the two call sites from reading an ambient theme
/// that only one of them wants.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    required this.activeIndex,
    required this.onTap,
    required this.activeColor,
    required this.inactiveColor,
    super.key,
  });

  final int activeIndex;
  final ValueChanged<int> onTap;
  final Color activeColor;
  final Color inactiveColor;

  static const _tabs = [
    (label: 'Beranda', activeIcon: Icons.home, inactiveIcon: Icons.home_outlined),
    (
      label: 'Riwayat',
      activeIcon: Icons.receipt_long,
      inactiveIcon: Icons.receipt_long_outlined,
    ),
    (
      label: 'Kategori',
      activeIcon: Icons.category,
      inactiveIcon: Icons.category_outlined,
    ),
    (label: 'Profil', activeIcon: Icons.person, inactiveIcon: Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSizes.screenPadding,
        right: AppSizes.screenPadding,
        bottom: MediaQuery.paddingOf(context).bottom + AppSizes.navBarMargin,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [palette.navShadow],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppSizes.navGlassBlur,
              sigmaY: AppSizes.navGlassBlur,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.navGlass,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SizedBox(
                  height: AppSizes.bottomNavBarHeight,
                  child: Row(
                    children: [
                      for (final (index, tab) in _tabs.indexed)
                        Expanded(
                          child: _NavSlot(
                            label: tab.label,
                            activeIcon: tab.activeIcon,
                            inactiveIcon: tab.inactiveIcon,
                            isActive: index == activeIndex,
                            activeColor: activeColor,
                            inactiveColor: inactiveColor,
                            activeFill: palette.navActiveFill,
                            onTap: () => onTap(index),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.isActive,
    required this.activeColor,
    required this.inactiveColor,
    required this.activeFill,
    required this.onTap,
  });

  static const _activeSize = 28.0;
  static const _inactiveSize = 22.0;

  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final bool isActive;
  final Color activeColor;
  final Color inactiveColor;
  final Color activeFill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(
      isActive ? activeIcon : inactiveIcon,
      color: isActive
          ? activeColor
          : inactiveColor.withValues(alpha: context.palette.inactiveNavOpacity),
      size: isActive ? _activeSize : _inactiveSize,
    );
    return Semantics(
      label: label,
      button: true,
      selected: isActive,
      child: InkWell(
        excludeFromSemantics: true,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Center(
          child: SizedBox(
            width: AppSizes.navActiveIndicatorWidth,
            height: AppSizes.navActiveIndicatorHeight,
            child: isActive
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: activeFill,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Center(child: glyph),
                  )
                : Center(child: glyph),
          ),
        ),
      ),
    );
  }
}
