import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/widgets/sheet_body.dart';

/// Base layout for Mode B screens: a brand header, then a sheet body.
/// The child fills the rest.
///
/// A screen whose header is more than a title passes [header] and [headerHeight] instead. The
/// height is a parameter rather than measured because the seam between the two canvases is
/// positioned from it, and a screen that straddles that seam needs to know where it is.
///
/// [leading] is for a screen that was pushed onto the stack, where there is something to go back
/// to. It centres the title, because a back button on the left would otherwise push a left-aligned
/// title off centre. A tab passes no [leading] and keeps the title against the left edge next to
/// its actions, which is right for a tab: there is no previous screen to return to, so a back
/// arrow there would be a control that cannot do anything.
///
/// The top inset is padding rather than a [SafeArea] so the brand gradient
/// reaches the status bar, and [SystemUiOverlayStyle.dark] keeps the status
/// bar icons readable on it. Do not swap either one back: the strip above
/// them is not painted by this screen.
class SheetScreen extends StatelessWidget {
  const SheetScreen({
    this.title = '',
    required this.child,
    this.actions = const [],
    this.leading,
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
  final Widget? leading;
  final Widget? header;
  final double? headerHeight;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.brandCanvasGradient),
        // Transparency keeps the gradient visible. The Material itself is the point:
        // pushed routes have no Scaffold above them, so without this the title and
        // every ink effect on the screen lose their Material context.
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            child: Column(
              children: [
                SizedBox(
                  height: header == null ? AppSizes.headerBarHeight : headerHeight,
                  child: header ?? _titleBar(),
                ),
                Expanded(child: SheetBody(headerHeight: 0, child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: leading == null ? _leftAlignedTitleBar() : _centredTitleBar(),
  );

  Widget _leftAlignedTitleBar() => Row(
    children: [
      Expanded(child: _title()),
      ...actions,
    ],
  );

  /// The title first and the row second, so the row is frontmost in the hit test. A title painted
  /// on top would sit over the button and take the tap meant for it.
  ///
  /// `Positioned.fill` rather than a bare child: a `Stack` child without it is loosely
  /// constrained, so a title wider than the screen would overflow instead of ellipsizing.
  Widget _centredTitleBar() => Stack(
    children: [
      Positioned.fill(child: Center(child: _title())),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [leading!, ...actions],
      ),
    ],
  );

  Widget _title() => Text(
    title,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyles.displayHeading.copyWith(color: AppColors.textOnBrandPrimary),
  );
}
