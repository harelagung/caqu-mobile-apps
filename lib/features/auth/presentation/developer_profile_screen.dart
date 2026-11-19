import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';

typedef _Member = ({String name, String nim, String photo});

const _members = <_Member>[
  (name: 'Harel Agung Nugroho', nim: '19231641', photo: 'assets/images/dev_harel.jpg'),
  (name: 'Friska Rani Puspa', nim: '19230018', photo: 'assets/images/dev_friska.jpg'),
  (name: 'Vanny Valisa', nim: '19230386', photo: 'assets/images/dev_vanny.jpg'),
  (name: 'Fahmi Aji', nim: '19230599', photo: 'assets/images/dev_fahmi.jpg'),
  (name: 'Nilam Kharisma', nim: '19231048', photo: 'assets/images/dev_nilam.jpg'),
  (
    name: 'Gemitha Parama Emilda Putri',
    nim: '19231054',
    photo: 'assets/images/dev_gemitha.jpg',
  ),
];

class DeveloperProfileScreen extends StatelessWidget {
  const DeveloperProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SheetScreen(
      title: 'Biodata Pengembang',
      leading: const SheetBackButton(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final photoWidth =
              (constraints.maxWidth - AppSizes.screenPadding * 2 - AppSpacing.md) / 2;
          final photoHeight = photoWidth * 5 / 4;
          final textScaler = MediaQuery.textScalerOf(context);
          final captionHeight =
              textScaler.scale(AppTextStyles.caption.fontSize!) *
              AppTextStyles.caption.height!;
          final nameHeight =
              textScaler.scale(AppTextStyles.bodyMedium.fontSize!) *
              AppTextStyles.bodyMedium.height! *
              2;
          final cardHeight =
              photoHeight +
              AppSpacing.sm +
              captionHeight +
              AppSpacing.xs +
              nameHeight +
              2;

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSpacing.lg,
              AppSizes.screenPadding,
              AppSpacing.xl,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.lg,
              mainAxisExtent: cardHeight,
            ),
            itemCount: _members.length,
            itemBuilder: (context, index) => _MemberCard(member: _members[index]),
          );
        },
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.member});

  final _Member member;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Image.asset(
              member.photo,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _MemberPhotoFallback(name: member.name),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'NIM ${member.nim}',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: context.palette.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          member.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
        ),
      ],
    );
  }
}

class _MemberPhotoFallback extends StatelessWidget {
  const _MemberPhotoFallback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.sheetElevated,
      child: Center(
        child: Text(
          name[0].toUpperCase(),
          style: AppTextStyles.displayHeading.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
      ),
    );
  }
}
