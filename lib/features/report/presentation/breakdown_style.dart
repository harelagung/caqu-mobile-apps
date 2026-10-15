import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';

/// The style of a breakdown row. The query coalesces a null category's colour to 0, so 0 is the
/// uncategorised marker and has to fall back rather than paint transparent.
CategoryStyle breakdownStyle(CategoryBreakdown row) =>
    row.colorValue == 0 ? uncategorisedStyle : styleFor(row.colorValue, row.iconCode);
