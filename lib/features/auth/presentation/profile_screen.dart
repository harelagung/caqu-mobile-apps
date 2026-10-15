import 'package:caqu/core/utils/app_version.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/data/profile_repository_shared_prefs.dart';
import 'package:caqu/features/auth/presentation/about_sheet.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/auth/presentation/change_pin_screen.dart';
import 'package:caqu/features/auth/presentation/create_pin_screen.dart';
import 'package:caqu/features/auth/presentation/reset_data_dialog.dart';
import 'package:caqu/features/category/presentation/category_list_screen.dart';
import 'package:caqu/features/wallet/presentation/dompet_screen.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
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
    final pinConfigured = ref.watch(pinConfiguredProvider);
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

    // Null until the read lands, so the row cannot be pressed against a state it does not know.
    final VoidCallback? toggleLock = !pinConfigured.hasValue
        ? null
        : () => pinConfigured.value == true
              ? _disableLock(context, ref)
              : _enableLock(context, ref);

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
                      icon: Icons.lock_outline,
                      label: 'Kunci Aplikasi',
                      // The whole row toggles, not just the switch. A 32 dp switch at the
                      // trailing edge is a target nobody aims at on a 56 dp row that looks
                      // exactly as pressable as the rest of the screen.
                      onTap: toggleLock,
                      trailing: _LockSwitch(
                        enabled: pinConfigured.value == true,
                        onChanged: (value) => value
                            ? _enableLock(context, ref)
                            : _disableLock(context, ref),
                      ),
                    ),
                    // Nothing to change when there is no PIN, so the row does not exist rather
                    // than existing disabled.
                    if (pinConfigured.value == true)
                      SettingsMenuTile(
                        icon: Icons.pin_outlined,
                        label: 'Ganti PIN',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ChangePinScreen(),
                          ),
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
    final entered = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: current),
    );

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

/// Owns the field's controller for exactly as long as the field is mounted. Disposing it beside
/// `showDialog` is too early: the dialog's exit animation still builds the [TextField] after the
/// future completes, and a disposed controller there throws.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah nama'),
      content: TextField(
        controller: _controller,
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
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// The switch and the two transitions it drives. Turning the lock on pushes [CreatePinScreen];
/// turning it off asks first, because the answer costs the user the one thing the lock was for.
class _LockSwitch extends StatelessWidget {
  const _LockSwitch({required this.enabled, required this.onChanged});

  final bool enabled;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: enabled,
      onChanged: onChanged,
      // The stock M3 thumb is a rounded rectangle that reads as a slider on a dark sheet, and it
      // ignores the app's type. Painting it from the tokens keeps the row looking like this app.
      //
      // The off track is `darkSheetElevated`, not `darkSheet`: the row already sits on
      // `darkSheet`, so a track in that colour is a track the user cannot see.
      activeThumbColor: AppColors.peachBackground,
      activeTrackColor: AppColors.darkSheetElevated,
      inactiveThumbColor: AppColors.textOnDarkSecondary,
      inactiveTrackColor: AppColors.darkSheetElevated,
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.hairline),
    );
  }
}

Future<void> _enableLock(BuildContext context, WidgetRef ref) async {
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const CreatePinScreen()));
  if (!context.mounted) return;
  // Arming the lock is not the same as being locked out of it. The user just proved they know
  // the PIN by typing it twice, and `locked` is already true if the app was ever backgrounded;
  // without this the Profile screen would be replaced by a lock screen a gesture after setting it.
  ref.read(lockedProvider.notifier).unlock();
}

Future<void> _disableLock(BuildContext context, WidgetRef ref) async {
  final confirmed = await showConfirmDialog(
    context: context,
    title: 'Matikan Kunci Aplikasi?',
    body:
        'Siapa pun yang memegang ponsel ini akan bisa membaca catatan dan saldomu tanpa PIN. '
        '"Hapus Semua Data" juga tidak akan lagi meminta PIN sebelum menghapus.',
    confirmLabel: 'Matikan',
    destructiveColor: AppColors.expenseNegative,
  );
  if (confirmed != true || !context.mounted) return;
  final failure = await AsyncValue.guard(
    ref.read(pinConfiguredProvider.notifier).disable,
  );
  if (!context.mounted) return;
  if (failure.hasError) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Gagal mematikan kunci')));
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
