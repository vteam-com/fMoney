import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/dialogs/csv_column_mapper_dialog.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

const int _minHeaderColumnCount = 3;
const int _maxPreviewRows = 10;
const int _rowPreviewMaxLength = 100;
const int _rowNumberOffset = 1;
const int _dateScoreWeight = 10;
const int _descriptionScoreWeight = 8;
const int _amountScoreWeight = 9;
const int _bonusAllTypes = 15;
const int _bonusDatePlusOne = 8;
const int _preferredColumnCountMin = 3;
const int _preferredColumnCountMax = 5;
const int _preferredColumnBonus = 5;

/// Lists the first rows of a sheet so the user picks the one holding the column headers, the likeliest one picked
/// at first.
class XlsxHeaderRowSelectorDialog extends StatefulWidget {
  /// Creates the list of [rows]; the picked row index is kept in [selectedRowIndex].
  const XlsxHeaderRowSelectorDialog({
    super.key,
    required this.rows,
    required this.selectedRowIndex,
  });

  /// Rows of the sheet offered.
  final List<List<String>> rows;

  /// Index in [rows] of the picked row, -1 when none can be; set to the likeliest header row at first.
  final ValueNotifier<int> selectedRowIndex;

  @override
  State<XlsxHeaderRowSelectorDialog> createState() => _XlsxHeaderRowSelectorDialogState();
}

class _XlsxHeaderRowSelectorDialogState extends State<XlsxHeaderRowSelectorDialog> {
  late List<List<String>> _filteredRows;

  late List<int> _originalIndices;

  @override
  void initState() {
    super.initState();

    // Filter rows to only include those with 3 or more columns and track original indices
    _filteredRows = <List<String>>[];
    _originalIndices = <int>[];
    for (int i = 0; i < widget.rows.length; i++) {
      if (widget.rows[i].length >= _minHeaderColumnCount) {
        _filteredRows.add(widget.rows[i]);
        _originalIndices.add(i);
      }
    }

    // Find the best row to select by default (index in _filteredRows)
    final int filteredIndex = _findBestHeaderRowIndex(_filteredRows);
    // Convert to original index for return value
    int selectedRowIndex = filteredIndex >= 0 ? _originalIndices[filteredIndex] : -1;
    if (selectedRowIndex < 0 && _originalIndices.isNotEmpty) {
      selectedRowIndex = _originalIndices[0]; // Fallback to first available row
    }
    widget.selectedRowIndex.value = selectedRowIndex;
  }

  @override
  Widget build(BuildContext context) {
    final int maxRowsToShow = _originalIndices.length > _maxPreviewRows ? _maxPreviewRows : _originalIndices.length;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            AppL10n.tr(
              AppTranslationKeys.selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent,
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          gapNormal(),
          if (_originalIndices.isEmpty)
            Text(
              AppL10n.tr(AppTranslationKeys.noRowsFoundWith3OrMoreColumns),
              style: const TextStyle(fontStyle: FontStyle.italic),
            )
          else
            SectionCard(
              separated: true,
              children: List<Widget>.generate(maxRowsToShow, (int index) {
                final int originalIndex = _originalIndices[index];
                final String rowText = widget.rows[originalIndex].join(' | ');
                final String rowPreview = rowText.length > _rowPreviewMaxLength
                    ? '${rowText.substring(0, _rowPreviewMaxLength)}...'
                    : rowText;
                return GroupedRow.choice(
                  title: AppL10n.tr(
                    AppTranslationKeys.rowIndex,
                    params: <String, String>{
                      'index': (originalIndex + _rowNumberOffset).toString(),
                    },
                  ),
                  subtitle: Text(
                    rowPreview,
                    style: const TextStyle(fontSize: SizeForText.small),
                    overflow: TextOverflow.ellipsis,
                  ),
                  isSelected: widget.selectedRowIndex.value == originalIndex,
                  onSelected: () => setState(() => widget.selectedRowIndex.value = originalIndex),
                );
              }),
            ),
          if (_originalIndices.length > _maxPreviewRows)
            _buildFootnote(
              AppL10n.tr(
                AppTranslationKeys.showingFirstMaxrowsOfRowcountEligibleRows,
                params: <String, String>{
                  'maxRows': _maxPreviewRows.toString(),
                  'rowCount': _originalIndices.length.toString(),
                },
              ),
            )
          else if (_originalIndices.isNotEmpty)
            _buildFootnote(
              AppL10n.tr(
                AppTranslationKeys.showingRowcountEligibleRowsExcludedRowsWith3Columns,
                params: <String, String>{
                  'rowCount': _originalIndices.length.toString(),
                },
              ),
            ),
        ],
      ),
    );
  }

  /// Builds the small note under the rows saying how many of them are listed.
  Widget _buildFootnote(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: SizeForPadding.normal),
      child: Text(
        text,
        style: TextStyle(
          fontSize: SizeForText.small,
          color: getColorTheme(context).onSurfaceVariant,
        ),
      ),
    );
  }

  /// Scores rows to find the most likely header row for financial data.
  int _findBestHeaderRowIndex(List<List<String>> rows) {
    if (rows.isEmpty) {
      return -1;
    }

    // Same header keywords as the column mapper (case insensitive)
    int bestIndex = -1;
    int highestScore = -1;

    for (int i = 0; i < rows.length; i++) {
      final List<String> row = rows[i];
      final List<String> headers = row.map((String cell) => cell.trim().toLowerCase()).toList();

      int score = 0;

      // Count matches for each type
      final int dateMatches = headers.where((String h) => csvDateColumnPatterns.any(h.contains)).length;
      final int descMatches = headers.where((String h) => csvDescriptionColumnPatterns.any(h.contains)).length;
      final int amountMatches = headers.where((String h) => csvAmountColumnPatterns.any(h.contains)).length;

      // Score based on having matches for different types
      score += dateMatches * _dateScoreWeight;
      score += descMatches * _descriptionScoreWeight;
      score += amountMatches * _amountScoreWeight;

      // Bonus for having a good combination (date + description + amount/value)
      if (dateMatches > 0 && descMatches > 0 && amountMatches > 0) {
        score += _bonusAllTypes; // Significant bonus for having all three types
      } else if (dateMatches > 0 && (descMatches > 0 || amountMatches > 0)) {
        score += _bonusDatePlusOne; // Medium bonus for date plus at least one other type
      }

      // Prefer rows with 3-5 columns (typical for financial data)
      final int columnCount = row.length;
      if (columnCount >= _preferredColumnCountMin && columnCount <= _preferredColumnCountMax) {
        score += _preferredColumnBonus;
      }

      // Update best index if this row has higher score
      if (score > highestScore) {
        highestScore = score;
        bestIndex = i;
      }
    }

    return bestIndex;
  }
}

/// Shows the first [rows] of a sheet for the user to pick the header row; returns its index in [rows], or null
/// when the user cancels.
Future<int?> showXlsxHeaderRowSelectorDialog({
  required BuildContext context,
  required List<List<String>> rows,
}) async {
  final ValueNotifier<int> selectedRowIndex = ValueNotifier<int>(-1);
  int? picked;
  await adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.selectHeaderRow),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.confirm),
        isPrimary: true,
        onPressed: () {
          picked = selectedRowIndex.value;
          Navigator.pop(context);
        },
      ),
    ],
    child: XlsxHeaderRowSelectorDialog(rows: rows, selectedRowIndex: selectedRowIndex),
  );
  selectedRowIndex.dispose();
  return picked;
}
