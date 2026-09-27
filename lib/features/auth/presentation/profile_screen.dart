import 'package:caqu/core/utils/app_version.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/data/profile_repository_shared_prefs.dart';
import 'package:caqu/features/auth/presentation/about_sheet.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/auth/presentation/change_pin_screen.dart';
import 'package:caqu/features/auth/presentation/reset_data_dialog.dart';
import 'package:caqu/features/category/presentation/category_list_screen.dart';
import 'package:caqu/features/wallet/presentation/dompet_screen.dart';
import 'package:caqu/widgets/icon_text_row.dart';
import 'package:caqu/widgets/profile_header.dart';
import 'package:caqu/widgets/quick_action_card.dart';
import 'package:caqu/widgets/settings_menu_tile.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode B, and the only tab that is not a list.
///
/// The three quick actions straddle the seam as a `Stack` sibling of the [SheetScreen] rather than
/// as children of it. The dark sheet clips to its rounded corners, so a card placed inside it
/// cannot cross the seam no matter how far it is translated up.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref
        .watch(userNameProvider)
        .when(data: (value) => value, loading: () => '', error: (error, stack) => '');
    final avatar = ref
        .watch(avatarColorProvider)
        .when(
          data: (value) => value,
          loading: () => defaultAvatarColor,
          error: (error, stack) => defaultAvatarColor,
        );

    return Stack(
      children: [
        SheetScreen(
          header: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
            child: ProfileHeader(
              greeting: 'Halo',
              name: name,
              avatarColor: Color(avatar),
              onEdit: () => _editName(context, ref, name),
            ),
          ),
          headerHeight: AppSizes.profileHeaderHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The part of the quick action band that hangs below the seam. The body does not
              // scroll, so nothing can travel behind the cards.
              const SizedBox(
                height:
                    AppSizes.quickActionRowHeight - AppSizes.quickActionCardsAboveSeam,
              ),
              const SizedBox(height: AppSpacing.xl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SettingsMenuTile(
                      icon: Icons.pin_outlined,
                      label: 'Ganti PIN',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const ChangePinScreen()),
                      ),
                    ),
                    SettingsMenuTile(
                      icon: Icons.delete_sweep_outlined,
                      label: 'Hapus Semua Data',
                      onTap: () => showResetDataDialog(context),
                    ),
                    SettingsMenuTile(
                      icon: Icons.info_outline,
                      label: 'Tentang Caqu',
                      onTap: () => showTentangCaquSheet(context),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenPadding,
                  AppSpacing.md,
                  AppSizes.screenPadding,
                  AppSpacing.lg,
                ),
                child: Text(
                  appVersionLabel,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textOnDarkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: AppSizes.screenPadding,
          right: AppSizes.screenPadding,
          top:
              MediaQuery.paddingOf(context).top +
              AppSizes.profileHeaderHeight -
              AppSizes.quickActionCardsAboveSeam,
          child: SizedBox(
            height: AppSizes.quickActionRowHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: QuickActionCard(
                    icon: Icons.category_outlined,
                    label: 'Kategori',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CategoryListScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: QuickActionCard(
                    icon: Icons.account_balance_wallet,
                    label: 'Dompet',
                    onTap: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute<void>(builder: (_) => const DompetScreen())),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: QuickActionCard(
                    icon: Icons.help_outline,
                    label: 'Bantuan',
                    onTap: () => showBantuanSheet(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final controller = TextEditingController(text: current);
    final entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah nama'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLines: 1,
          decoration: const InputDecoration(
            labelText: 'Nama',
            hintText: 'Kosongkan untuk memakai sapaan saja',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (entered == null || !context.mounted) return;
    final failure = await AsyncValue.guard(
      () => ref.read(userNameProvider.notifier).write(entered),
    );
    if (!context.mounted) return;
    if (failure.hasError) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gagal menyimpan nama')));
    }
  }
}

/// A short sheet, not a screen and not a web view. The tips are about this app specifically:
/// where the data lives, what the PIN does and does not protect, and the two gestures that are
/// not discoverable without being described.
Future<void> showBantuanSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  builder: (context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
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
            'Bantuan',
            style: AppTextStyles.titleLarge.copyWith(color: AppColors.textOnDarkPrimary),
          ),
          SizedBox(height: AppSpacing.md),
          IconTextRow(
            icon: Icons.phonelink_lock_outlined,
            text: 'Semua data disimpan di perangkat ini. Caqu tidak pernah terhubung ke server.',
          ),
          IconTextRow(
            icon: Icons.lock_outline,
            text: 'PIN 4 angka mengunci aplikasi. Simpan baik-baik, Caqu tidak bisa mengirimkannya untukmu.',
          ),
          IconTextRow(
            icon: Icons.swipe_left_outlined,
            text: 'Geser transaksi ke kiri di Riwayat untuk menghapusnya, lalu ketuk Urungkan sebelum snackbar hilang.',
          ),
          IconTextRow(
            icon: Icons.category_outlined,
            text: "Transaksi tanpa kategori tetap dihitung di laporan sebagai 'Tanpa Kategori'.",
          ),
        ],
      ),
    ),
  ),
);
