import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';

/// A category's colour and icon, and the 18% tint derived from them.
///
/// DESIGN.md 5.2 asks for the category-to-style map to live in one place rather than being
/// hardcoded per widget. This is that place. The tile background is derived rather than stored
/// so a category cannot be given a tile colour that fails contrast against its icon.
@immutable
class CategoryStyle {
  const CategoryStyle({required this.color, required this.icon});

  static const double tileTint = 0.18;

  static const double minInkContrast = 4.5;

  final Color color;
  final IconData icon;

  Color tiledBackground(BuildContext context) =>
      Color.alphaBlend(color.withValues(alpha: tileTint), context.palette.sheetElevated);

  Color ink(BuildContext context) {
    var candidate = color;
    final background = tiledBackground(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    while (_contrast(candidate, background) < minInkContrast) {
      final hsl = HSLColor.fromColor(candidate);
      final lightness = dark ? hsl.lightness + 0.05 : hsl.lightness - 0.05;
      if (lightness >= 1) return const HSLColor.fromAHSL(1, 0, 0, 1).toColor();
      if (lightness <= 0) return const HSLColor.fromAHSL(1, 0, 0, 0).toColor();
      candidate = hsl.withLightness(lightness).toColor();
    }
    return candidate;
  }

  static double _contrast(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    return (lighter + 0.05) / (darker + 0.05);
  }
}

const styleMakanan = CategoryStyle(
  color: AppColors.categoryMakanan,
  icon: Icons.restaurant,
);
const styleBelanja = CategoryStyle(
  color: AppColors.categoryBelanja,
  icon: Icons.shopping_bag,
);
const styleTransport = CategoryStyle(
  color: AppColors.categoryTransport,
  icon: Icons.directions_bus,
);
const styleHiburan = CategoryStyle(
  color: AppColors.categoryHiburan,
  icon: Icons.local_activity,
);
const styleTagihan = CategoryStyle(
  color: AppColors.categoryTagihan,
  icon: Icons.receipt_long,
);
const styleCicilan = CategoryStyle(
  color: AppColors.categoryTagihan,
  icon: Icons.credit_card,
);
const styleKeluarga = CategoryStyle(color: AppColors.categoryKesehatan, icon: Icons.home);
const styleTempatTinggal = CategoryStyle(
  color: AppColors.categoryTagihan,
  icon: Icons.home,
);
const styleKesehatan = CategoryStyle(
  color: AppColors.categoryKesehatan,
  icon: Icons.medical_services,
);
const stylePendidikan = CategoryStyle(
  color: AppColors.categoryPendidikan,
  icon: Icons.school,
);
const styleLainnya = CategoryStyle(
  color: AppColors.categoryLainnya,
  icon: Icons.more_horiz,
);

const seedCategoryStyles = <String, CategoryStyle>{
  'Makanan': styleMakanan,
  'Belanja': styleBelanja,
  'Transport': styleTransport,
  'Hiburan': styleHiburan,
  'Tagihan': styleTagihan,
  'Cicilan': styleCicilan,
  'Kebutuhan Keluarga': styleKeluarga,
  'Tempat Tinggal': styleTempatTinggal,
  'Kesehatan': styleKesehatan,
  'Pendidikan': stylePendidikan,
  'Lainnya': styleLainnya,
};

const uncategorisedStyle = styleLainnya;

/// Resolves a stored `icon_code` back to one of the [categoryIconOptions] constants.
///
/// Not a convenience: Flutter 3.47 marks `IconData.codePoint` and `fontFamily` `@mustBeConst`,
/// because the release icon tree shaker can only see glyphs reached through const constructors. A
/// runtime `IconData(0xE88E, fontFamily: 'MaterialIcons')` compiles, analyzes with a warning, and
/// then renders nothing in a release build. Looking the code point up in the fixed set keeps every
/// icon const-reachable; an unrecognised code falls back rather than failing.
IconData iconForCode(int codePoint) {
  for (final icon in categoryIconOptions) {
    if (icon.codePoint == codePoint) return icon;
  }
  return styleLainnya.icon;
}

/// The style for a stored category row. Same lookup rule as [iconForCode].
CategoryStyle styleFor(int colorValue, int iconCode) =>
    CategoryStyle(color: Color(colorValue), icon: iconForCode(iconCode));

/// The eight swatches offered by the category form. A fixed set, because six of the more
/// obvious saturated colours fail 3:1 against a light icon. See DESIGN.md 3.1.
const categoryColorOptions = <Color>[
  AppColors.categoryMakanan,
  AppColors.categoryBelanja,
  AppColors.categoryTransport,
  AppColors.categoryHiburan,
  AppColors.categoryTagihan,
  AppColors.categoryKesehatan,
  AppColors.categoryPendidikan,
  AppColors.categoryLainnya,
];

/// Forty silhouettes, fixed. No search dialog and no icon browser: the picker is a grid, and a
/// user's own categories still land on something visually distinct from the eight seeds.
const categoryIconOptions = <IconData>[
  Icons.restaurant,
  Icons.local_cafe,
  Icons.fastfood,
  Icons.local_dining,
  Icons.set_meal,
  Icons.cake,
  Icons.shopping_bag,
  Icons.shopping_cart,
  Icons.local_mall,
  Icons.store,
  Icons.redeem,
  Icons.card_giftcard,
  Icons.directions_car,
  Icons.directions_bus,
  Icons.directions_bike,
  Icons.train,
  Icons.flight,
  Icons.local_taxi,
  Icons.two_wheeler,
  Icons.local_activity,
  Icons.sports_esports,
  Icons.movie,
  Icons.music_note,
  Icons.casino,
  Icons.nightlight,
  Icons.receipt_long,
  Icons.description,
  Icons.lightbulb,
  Icons.payments,
  Icons.account_balance_wallet,
  Icons.savings,
  Icons.credit_card,
  Icons.attach_money,
  Icons.home,
  Icons.pets,
  Icons.child_care,
  Icons.school,
  Icons.fitness_center,
  Icons.medical_services,
  Icons.more_horiz,
];
