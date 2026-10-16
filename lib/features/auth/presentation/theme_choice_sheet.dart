import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:flutter/material.dart';

String themeChoiceLabel(ThemeChoice choice) => switch (choice) {
  ThemeChoice.system => 'Otomatis',
  ThemeChoice.light => 'Terang',
  ThemeChoice.dark => 'Gelap',
};

Future<void> showThemeChoiceSheet(
  BuildContext context, {
  required ThemeChoice current,
  required ValueChanged<ThemeChoice> onSelect,
}) => showModalBottomSheet<void>(
  context: context,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSpacing.md,
        AppSizes.screenPadding,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mode Tampilan',
            style: AppTextStyles.titleLarge.copyWith(color: context.palette.textPrimary),
          ),
          SizedBox(height: AppSpacing.sm),
          RadioGroup<ThemeChoice>(
            groupValue: current,
            onChanged: (selected) {
              if (selected != null) {
                Navigator.of(context).pop();
                onSelect(selected);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final choice in ThemeChoice.values)
                  RadioListTile<ThemeChoice>(
                    value: choice,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      themeChoiceLabel(choice),
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: context.palette.textPrimary,
                      ),
                    ),
                    subtitle: choice == ThemeChoice.system
                        ? Text(
                            'Mengikuti tema HP',
                            style: AppTextStyles.caption.copyWith(
                              color: context.palette.textSecondary,
                            ),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);
