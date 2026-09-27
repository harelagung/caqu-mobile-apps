import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Greeting, name, and a colour chip standing in for a photo.
///
/// An empty [name] hides the name line and the avatar together. Rendering either one without
/// anything to put in it reserves a heading's worth of height for a blank, and an avatar with no
/// letter is a photo that never loaded rather than a name the user has not set yet.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.greeting,
    required this.name,
    required this.avatarColor,
    required this.onEdit,
    super.key,
  });

  final String greeting;
  final String name;
  final Color avatarColor;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final hasName = name.isNotEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                greeting,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textOnPeachSecondary,
                ),
              ),
              if (hasName) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.displayHeading.copyWith(
                    color: AppColors.textOnPeachPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          onPressed: onEdit,
          tooltip: 'Ubah nama',
          icon: const Icon(Icons.edit_outlined),
          color: AppColors.textOnPeachSecondary,
        ),
        if (hasName) ...[
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            label: 'Foto profil $name',
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: avatarColor,
                // The chip is a light tint on a light header: the default avatar measures 1.09:1
                // against the peach, which is no boundary at all. The ring is what makes the
                // placeholder read as a shape, and it keeps the near-black letter legible on the
                // light fill instead of forcing both of them to change.
                border: Border.all(color: AppColors.navInactiveOnPeach, width: 2),
              ),
              child: Text(
                name[0].toUpperCase(),
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.textOnPeachPrimary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
