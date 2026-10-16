import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:flutter/material.dart';

const _navBottomClearance = AppSpacing.sm;

/// Four icon slots, evenly spaced, clear of the bottom system inset.
///
/// Colours are parameters, not a theme read. This bar sits on the brand canvas on Home and on
/// the sheet on Riwayat, Kategori and Profile, and ambient lookup is how one of the two
/// ends up wrong.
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
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.hardEdge,
      child: Padding(
        padding: EdgeInsets.only(
          top: AppSpacing.xs,
          bottom: MediaQuery.paddingOf(context).bottom + _navBottomClearance,
        ),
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
                    onTap: () => onTap(index),
                  ),
                ),
            ],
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
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: AppSizes.minTouchTarget,
        height: AppSizes.minTouchTarget,
        child: Semantics(
          label: label,
          button: true,
          selected: isActive,
          child: InkWell(
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: onTap,
            child: Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive
                  ? activeColor
                  : inactiveColor.withValues(alpha: context.palette.inactiveNavOpacity),
              size: isActive ? _activeSize : _inactiveSize,
            ),
          ),
        ),
      ),
    );
  }
}
