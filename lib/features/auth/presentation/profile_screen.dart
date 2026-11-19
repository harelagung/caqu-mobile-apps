import 'package:caqu/core/utils/app_version.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/data/profile_repository_shared_prefs.dart';
import 'package:caqu/features/auth/presentation/about_sheet.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/auth/presentation/change_pin_screen.dart';
import 'package:caqu/features/auth/presentation/create_pin_screen.dart';
import 'package:caqu/features/auth/presentation/developer_profile_screen.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:caqu/features/auth/presentation/reset_data_dialog.dart';
import 'package:caqu/features/auth/presentation/theme_choice_sheet.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:caqu/widgets/icon_text_row.dart';
import 'package:caqu/widgets/profile_header.dart';
import 'package:caqu/widgets/settings_menu_tile.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode B, and the only tab that is not a list.
///
/// Brand header with the profile identity, then the sheet with the settings rows.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinConfigured = ref.watch(pinConfiguredProvider);
    final themeChoice = ref.watch(themeChoiceProvider);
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

    return SheetScreen(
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
          const SizedBox(height: AppSpacing.lg),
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
                    onChanged: (value) =>
                        value ? _enableLock(context, ref) : _disableLock(context, ref),
                  ),
                ),
                // Nothing to change when there is no PIN, so the row does not exist rather
                // than existing disabled.
                if (pinConfigured.value == true)
                  SettingsMenuTile(
                    icon: Icons.pin_outlined,
                    label: 'Ganti PIN',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ChangePinScreen()),
                    ),
                  ),
                SettingsMenuTile(
                  icon: Icons.dark_mode_outlined,
                  label: 'Mode Tampilan',
                  showChevron: themeChoice.hasValue,
                  onTap: !themeChoice.hasValue
                      ? null
                      : () => _chooseTheme(context, ref, themeChoice.value!),
                  trailing: !themeChoice.hasValue
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              themeChoiceLabel(themeChoice.value!),
                              style: AppTextStyles.caption.copyWith(
                                color: context.palette.textSecondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.chevron_right,
                              color: context.palette.textSecondary,
                              size: 22,
                            ),
                          ],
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
                SettingsMenuTile(
                  icon: Icons.groups_outlined,
                  label: 'Biodata Pengembang',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DeveloperProfileScreen(),
                    ),
                  ),
                ),
                SettingsMenuTile(
                  icon: Icons.help_outline,
                  label: 'Bantuan',
                  onTap: () => showBantuanSheet(context),
                ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSpacing.md,
              AppSizes.screenPadding,
              navBarClearance(context) + AppSpacing.md,
            ),
            child: Text(
              appVersionLabel,
              style: AppTextStyles.caption.copyWith(color: context.palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeChoice current,
  ) async {
    await showThemeChoiceSheet(
      context,
      current: current,
      onSelect: (choice) async {
        final failure = await AsyncValue.guard(
          () => ref.read(themeChoiceProvider.notifier).write(choice),
        );
        if (!context.mounted) return;
        if (failure.hasError) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Gagal menyimpan mode tampilan')));
        }
      },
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
      title: Text(
        'Ubah nama',
        style: AppTextStyles.titleMedium.copyWith(color: context.palette.textPrimary),
      ),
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
      // The stock M3 thumb is a rounded rectangle that reads as a slider, and it
      // ignores the app's type. Painting it from the tokens keeps the row looking like this app.
      activeThumbColor: context.palette.focusForeground,
      activeTrackColor: context.palette.focusBorder,
      inactiveThumbColor: context.palette.textSecondary,
      inactiveTrackColor: context.palette.hairline,
      trackOutlineColor: WidgetStatePropertyAll(context.palette.inputBorder),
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
    destructiveColor: context.palette.expenseNegative,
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
            style: AppTextStyles.titleLarge.copyWith(color: context.palette.textPrimary),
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
