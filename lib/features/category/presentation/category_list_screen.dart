import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/presentation/category_form_screen.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/loading_state.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode B. Tapping a row edits it, and the form's app bar is where the delete lives.
class CategoryListScreen extends ConsumerWidget {
  const CategoryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    final counts = ref.watch(categoryCountsProvider).value ?? const <int, int>{};

    return Stack(
      children: [
        SheetScreen(
          title: 'Kategori',
          child: categories.when(
            loading: () => const LoadingState(),
            error: (error, stack) => ErrorState(
              message: 'Gagal memuat kategori. Coba lagi.',
              onRetry: () => ref.invalidate(categoryListProvider),
            ),
            data: (rows) => rows.isEmpty
                ? EmptyState(
                    title: 'Belum ada kategori',
                    body: 'Kategori mengelompokkan transaksi agar laporan terbaca.',
                    actionLabel: 'Tambah Kategori',
                    onAction: () => _openForm(context),
                  )
                : ListView.separated(
                    padding: EdgeInsets.only(
                      top: AppSpacing.sm,
                      bottom: navBarClearance(context) + AppSizes.menuRowHeight,
                    ),
                    itemCount: rows.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) => _Row(
                      category: rows[index],
                      count: counts[rows[index].id],
                      onTap: () => _openForm(context, category: rows[index]),
                    ),
                  ),
          ),
        ),
        Positioned(
          right: AppSizes.screenPadding,
          bottom: navBarClearance(context) + AppSpacing.sm,
          child: FloatingActionButton.extended(
            heroTag: 'kategoriAdd',
            onPressed: () => _openForm(context),
            backgroundColor: context.palette.focusBorder,
            foregroundColor: context.palette.focusForeground,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Tambah'),
          ),
        ),
      ],
    );
  }

  void _openForm(BuildContext context, {Category? category}) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => CategoryFormScreen(category: category)));
}

class _Row extends StatelessWidget {
  const _Row({required this.category, required this.count, required this.onTap});

  final Category category;

  /// Null while the counts are still loading. The row shows the name without a count rather than a
  /// placeholder, because a zero would be a lie and a dash would read as an answer.
  final int? count;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = styleFor(category.colorValue, category.iconCode);
    return Semantics(
      button: true,
      label: category.nama,
      child: Material(
        color: context.palette.sheet,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.listRowMinHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.categoryIconTile,
                    height: AppSizes.categoryIconTile,
                    decoration: BoxDecoration(
                      color: style.tiledBackground(context),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Icon(style.icon, color: style.ink(context), size: 22),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      category.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: context.palette.textPrimary,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '$count transaksi',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                  Icon(
                    Icons.chevron_right,
                    color: context.palette.textSecondary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
