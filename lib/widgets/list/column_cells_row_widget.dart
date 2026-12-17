import 'package:flutter/widgets.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';

/// The visible cells of [fields], sized by [columnWidths] to the room the row gets and rebuilt when they change,
/// so a header, body and footer built from the same inputs stay aligned.
class ColumnCellsRow extends StatelessWidget {
  /// Creates the row of [buildCell] per visible field and [buildGap] between neighbours; [matchCellHeights] makes
  /// every cell as tall as the tallest.
  const ColumnCellsRow({
    required this.columnWidths,
    required this.fields,
    required this.buildCell,
    required this.buildGap,
    super.key,
    this.matchCellHeights = false,
  });

  /// Builds the cell of the field at a field index, a given width wide.
  final Widget Function(int fieldIndex, double width) buildCell;

  /// Builds the gap after the visible column at a position, given the room shared by the cells.
  final Widget Function(int leftColumnPosition, double contentWidth) buildGap;

  /// The width ratios of the visible columns.
  final ColumnWidthsNotifier columnWidths;

  /// The fields shown, hidden ones included.
  final FieldDefinitions fields;

  /// Whether every cell is as tall as the tallest.
  final bool matchCellHeights;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: columnWidths,
      builder: (BuildContext _, Widget? _) => LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) {
          final Widget row = Row(
            children: buildVisibleColumnCells(
              fields: fields,
              ratios: columnWidths.value,
              maxWidth: constraints.maxWidth,
              buildCell: buildCell,
              buildGap: buildGap,
            ),
          );
          return matchCellHeights ? IntrinsicHeight(child: row) : row;
        },
      ),
    );
  }
}
