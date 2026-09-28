import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/widgets/dark_sheet.dart';

/// Base layout for Mode B screens: a peach header, then a dark sheet body.
/// The child fills the rest.
///
/// A screen whose header is more than a title passes [header] and [headerHeight] instead. The
/// height is a parameter rather than measured because the seam between the two canvases is
/// positioned from it, and a screen that straddles that seam needs to know where it is.
///
/// The top inset is padding rather than a [SafeArea] so the peach reaches the status bar, and
/// [SystemUiOverlayStyle.dark] keeps the status bar icons readable on it. Do not swap either
/// one back: the strip above them is not painted by this screen.
class SheetScreen extends StatelessWidget {
  const SheetScreen({
    this.title = '',
    required this.child,
    this.actions = const [],
    this.header,
    this.headerHeight,
    super.key,
  }) : assert(
         header != null || title != '',
         'A screen needs either a title or a custom header.',
       ),
       assert(
         header == null || headerHeight != null,
         'A custom header needs its height, because the seam is positioned from it.',
       );

  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? header;
  final double? headerHeight;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: AppColors.peachBackground,
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Column(
            children: [
              SizedBox(
                height: header == null ? AppSizes.headerBarHeight : headerHeight,
                child: header ?? _titleBar(),
              ),
              Expanded(child: DarkSheet(headerHeight: 0, child: child)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titleBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.displayHeading.copyWith(
              color: AppColors.textOnPeachPrimary,
            ),
          ),
        ),
        ...actions,
      ],
    ),
  );
}
