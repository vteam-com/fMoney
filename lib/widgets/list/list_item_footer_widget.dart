import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/columns/column_cell_helper.dart';
import 'package:money/widgets/list/column_aligned_row_widget.dart';
import 'package:money/widgets/list/column_cells_row_widget.dart';
import 'package:money/widgets/list/column_selection_checkbox_widget.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const int _footerBorderAlpha = 100;
const double _footerBorderWidth = 1;

/// A Row for a Table view.
///
/// The footer uses a pixel-aligned layout driven by [columnWidths] that matches
/// the list body and header widths.
class MyListItemFooter<T> extends StatelessWidget {
  const MyListItemFooter({
    required this.columns,
    required this.multiSelectionOn,
    required this.getColumnFooterWidget,
    required this.columnWidths,
    super.key,
    this.backgroundColor = Colors.transparent,
  });
  final Color backgroundColor;

  /// Shared column-width notifier for pixel-aligned layout.
  final ColumnWidthsNotifier columnWidths;
  final FieldDefinitions columns;
  final Widget? Function(AnyField field) getColumnFooterWidget;
  final bool multiSelectionOn;

  /// Builds the footer using a pixel-aligned layout that matches the body.
  @override
  Widget build(BuildContext context) {
    return ColumnAlignedRow(
      padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
      decoration: _decoration(context),
      selection: multiSelectionOn ? const ColumnSelectionCheckbox() : null,
      child: ColumnCellsRow(
        columnWidths: columnWidths,
        fields: columns,
        buildCell: (int i, double width) {
          final AnyField col = columns[i];
          return buildColumnCell(
            fixedWidth: width,
            child: Align(
              alignment: textAlignToAlignment(col.align),
              child: getColumnFooterWidget(col) ?? const SizedBox(),
            ),
          );
        },
        // A spacer matching the header/body drag-handle width.
        buildGap: (int _, double _) => const SizedBox(width: columnResizeHandleWidth),
      ),
    );
  }

  /// Decoration for the footer container, with a top border in the theme's outline color.
  BoxDecoration _decoration(BuildContext context) => BoxDecoration(
    color: backgroundColor,
    border: Border(
      top: BorderSide(
        color: getColorTheme(context).outline.withAlpha(_footerBorderAlpha),
        width: _footerBorderWidth,
      ),
    ),
  );
}
