import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const int _previewRowLimit = 5;
const double _columnHighlightAlpha = 0.5;
const double _cellHighlightAlpha = 0.2;
const int _exactHeaderMatchScoreBase = 1000;
const int _nonEmptyCellScoreWeight = 10;

// Header keywords shared with the XLSX header row picker, so the row it picks can be mapped here.

/// Header patterns for the Amount column, highest priority first; Portuguese and Spanish words come last.
/// A running balance is never an amount, so 'balance' and 'saldo' are intentionally absent.
const List<String> csvAmountColumnPatterns = <String>[
  'amount',
  'transaction amount',
  'value',
  'debit',
  'credit',
  'withdrawn',
  'withdrawal',
  'deposited',
  'deposit',
  'payment',
  'transfer amount',
  'charge',
  'fee',
  'cost',
  'price',
  'total',
  'valor',
  'montante',
  'entrada',
  'saida',
];

/// Header patterns for the Date column, highest priority first; Portuguese and Spanish words come last.
const List<String> csvDateColumnPatterns = <String>[
  'run date',
  'transaction date',
  'date',
  'posting date',
  'value date',
  'check date',
  'deposit date',
  'withdrawal date',
  'effective date',
  'processed date',
  'settlement date', // Last priority: often empty in investment exports
  'timestamp',
  'time',
  'data',
  'fecha',
  'dia',
];

/// Header patterns for the Description column, highest priority first; Portuguese and Spanish words come last.
const List<String> csvDescriptionColumnPatterns = <String>[
  'description',
  'transaction description',
  'action',
  'details',
  'memo',
  'reference',
  'payee',
  'vendor',
  'transaction',
  'narration',
  'remarks',
  'note',
  'comment',
  'merchant',
  'recipient',
  'supplier',
  'store',
  'desc',
  'detalhes',
];
const List<String> _quantityColumnPatterns = <String>[
  'quantity',
  'qty',
  'shares',
  'units',
  'amount of shares',
  'number of shares',
];
const List<String> _priceColumnPatterns = <String>[
  'price',
  'unit price',
  'share price',
  'value per share',
  'cost per share',
  'rate',
];

/// A column the CSV column mapper maps, with the header [patterns] that auto-detect it.
enum CsvColumnRole {
  /// When the transaction happened; a column with values in the preview wins over an empty one.
  date(csvDateColumnPatterns, isRequired: true, preferNonEmptyCells: true),

  /// What the transaction is.
  description(csvDescriptionColumnPatterns, isRequired: true),

  /// How much money moved.
  amount(csvAmountColumnPatterns, isRequired: true),

  /// Shares traded, for investment rows.
  quantity(_quantityColumnPatterns),

  /// Price of one share, for investment rows.
  price(_priceColumnPatterns);

  /// Creates a role auto-detected by [patterns].
  const CsvColumnRole(this.patterns, {this.isRequired = false, this.preferNonEmptyCells = false});

  /// Whether the import needs this column.
  final bool isRequired;

  /// Header patterns of the column, highest priority first.
  final List<String> patterns;

  /// Whether a column with values in the preview rows ranks higher.
  final bool preferNonEmptyCells;

  /// Caption of the role's column picker, marking optional roles.
  String get label {
    final String name = AppL10n.tr(switch (this) {
      CsvColumnRole.date => AppTranslationKeys.date,
      CsvColumnRole.description => AppTranslationKeys.description,
      CsvColumnRole.amount => AppTranslationKeys.amount,
      CsvColumnRole.quantity => AppTranslationKeys.quantity,
      CsvColumnRole.price => AppTranslationKeys.price,
    });
    return isRequired ? name : '$name (${AppL10n.tr(AppTranslationKeys.optional)})';
  }

  /// Color highlighting the role's column in the preview, none for the optional roles.
  Color? highlightOf(ColorScheme colorScheme) => switch (this) {
    CsvColumnRole.date => colorScheme.primary,
    CsvColumnRole.description => colorScheme.secondary,
    CsvColumnRole.amount => colorScheme.tertiary,
    CsvColumnRole.quantity || CsvColumnRole.price => null,
  };
}

/// Returns, for each role, the unique column id (see [buildUniqueColumnIds]) of the header that best matches it in
/// [headers], or null when none does; [dataRows] break ties for roles that prefer populated columns.
Map<CsvColumnRole, String?> autoDetectCsvColumns(List<String> headers, List<List<String>> dataRows) {
  final List<String> uniqueIds = buildUniqueColumnIds(headers);
  return <CsvColumnRole, String?>{
    for (final CsvColumnRole role in CsvColumnRole.values)
      role: switch (findBestMatchingColumnIndex(
        headers: headers,
        patterns: role.patterns,
        dataRows: dataRows,
        preferNonEmptyCells: role.preferNonEmptyCells,
      )) {
        < 0 => null,
        final int index => uniqueIds[index],
      },
  };
}

/// Column pickers, one per [CsvColumnRole], over a preview of the first rows highlighting the chosen columns.
class CsvColumnMapperDialog extends StatefulWidget {
  /// Creates the pickers over [headers], previewing [dataRows]; the choices are kept in [selected].
  const CsvColumnMapperDialog({
    super.key,
    required this.headers,
    required this.dataRows,
    required this.selected,
  });

  /// Rows previewed under the pickers.
  final List<List<String>> dataRows;

  /// Column names of the file.
  final List<String> headers;

  /// Unique column id chosen for each role, null when none is; updated as the user picks.
  final Map<CsvColumnRole, String?> selected;

  /// Creates state for the column mapper.
  @override
  State<CsvColumnMapperDialog> createState() => _CsvColumnMapperDialogState();
}

class _CsvColumnMapperDialogState extends State<CsvColumnMapperDialog> {
  /// Unique identifiers for each header (handles duplicates)
  late final List<String> _uniqueIds = buildUniqueColumnIds(widget.headers);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final CsvColumnRole role in CsvColumnRole.values) _buildDropdown(role),
          gapHuge(),
          Text(
            AppL10n.tr(AppTranslationKeys.dataPreviewFirst5Rows),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _buildPreviewTable(),
        ],
      ),
    );
  }

  /// Builds one preview cell showing [text] over [color].
  Widget _buildCell(String text, Color? color) {
    return Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal, vertical: SizeForPadding.medium),
      child: Text(text),
    );
  }

  /// Builds the picker of the column of [role].
  Widget _buildDropdown(CsvColumnRole role) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SizeForPadding.normal),
      child: MyDropdown<String>(
        expand: true,
        label: role.label,
        value: widget.selected[role],
        hint: AppL10n.tr(AppTranslationKeys.selectColumn),
        // Unique IDs (with a suffix when a header repeats) keep the values distinct.
        items: <String, String>{for (final String uniqueId in _uniqueIds) uniqueId: uniqueId},
        onChanged: (String? newValue) => setState(() => widget.selected[role] = newValue),
      ),
    );
  }

  /// Builds a preview table and highlights the currently selected columns.
  Widget _buildPreviewTable() {
    // Displaying only up to the first 5 data rows for preview
    final int previewRowCount = widget.dataRows.length > _previewRowLimit ? _previewRowLimit : widget.dataRows.length;
    if (previewRowCount == 0) {
      return Text(AppL10n.tr(AppTranslationKeys.noDataRowsToPreview));
    }

    // Theme-aware highlight of each chosen column, by column index; the first role choosing a column colors it
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Map<int, Color> highlights = <int, Color>{};
    for (final CsvColumnRole role in CsvColumnRole.values) {
      final int columnIndex = _uniqueIds.indexOf(widget.selected[role] ?? '');
      final Color? highlight = role.highlightOf(colorScheme);
      if (columnIndex >= 0 && highlight != null) {
        highlights.putIfAbsent(columnIndex, () => highlight);
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: <DataColumn>[
          for (int columnIndex = 0; columnIndex < widget.headers.length; columnIndex++)
            DataColumn(
              label: _buildCell(
                widget.headers[columnIndex],
                highlights[columnIndex]?.withValues(alpha: _columnHighlightAlpha),
              ),
            ),
        ],
        rows: <DataRow>[
          for (final List<String> row in widget.dataRows.take(previewRowCount))
            DataRow(
              cells: <DataCell>[
                // Missing cells show empty; extra cells beyond the headers are left out
                for (int columnIndex = 0; columnIndex < widget.headers.length; columnIndex++)
                  DataCell(
                    _buildCell(
                      columnIndex < row.length ? row[columnIndex] : '',
                      highlights[columnIndex]?.withValues(alpha: _cellHighlightAlpha),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Returns one id per header: the header itself, or `Header (n)` for its n-th repeat.
List<String> buildUniqueColumnIds(List<String> headers) {
  final Map<String, int> headerCounts = <String, int>{};
  return headers.map((String header) {
    final int count = (headerCounts[header] ?? 0) + 1;
    headerCounts[header] = count;
    return count == 1 ? header : '$header ($count)';
  }).toList();
}

/// Returns the column index of [mappedId], a value returned by the column mapper
/// (a unique id, so duplicated headers resolve to their own column), or -1.
int indexOfMappedColumn(List<String> headers, String mappedId) {
  final int uniqueIndex = buildUniqueColumnIds(headers).indexOf(mappedId);
  return uniqueIndex >= 0 ? uniqueIndex : headers.indexOf(mappedId);
}

/// Returns the index of the header that best matches [patterns], or -1.
///
/// An exact match beats a partial (contains) match, and earlier patterns win
/// over later ones. With [preferNonEmptyCells], columns populated in the first
/// [dataRows] rank higher.
int findBestMatchingColumnIndex({
  required List<String> headers,
  required List<String> patterns,
  List<List<String>> dataRows = const <List<String>>[],
  bool preferNonEmptyCells = false,
}) {
  int bestScore = -1;
  int bestIndex = -1;

  for (int headerIndex = 0; headerIndex < headers.length; headerIndex++) {
    final String headerLower = headers[headerIndex].toLowerCase().trim();

    for (int patternIndex = 0; patternIndex < patterns.length; patternIndex++) {
      final String patternLower = patterns[patternIndex].toLowerCase();
      final int priority = patterns.length - patternIndex;
      int score = -1;

      if (headerLower == patternLower) {
        score = _exactHeaderMatchScoreBase + priority;
      } else if (headerLower.contains(patternLower)) {
        score = priority;
      }

      if (score < 0) {
        continue;
      }

      if (preferNonEmptyCells) {
        // Prefer populated columns over empty matches (e.g., Run Date over empty Settlement Date).
        score += _countNonEmptyValuesInColumn(dataRows, headerIndex) * _nonEmptyCellScoreWeight;
      }

      if (score > bestScore) {
        bestScore = score;
        bestIndex = headerIndex;
      }
    }
  }

  return bestIndex;
}

/// Counts non-empty values of [columnIndex] in the preview rows of [dataRows].
int _countNonEmptyValuesInColumn(List<List<String>> dataRows, int columnIndex) {
  int count = 0;
  final int previewRowCount = dataRows.length > _previewRowLimit ? _previewRowLimit : dataRows.length;
  for (int i = 0; i < previewRowCount; i++) {
    final List<String> row = dataRows[i];
    if (columnIndex < row.length && row[columnIndex].trim().isNotEmpty) {
      count++;
    }
  }
  return count;
}

/// Shows the CSV column mapper over [headers], previewing [dataRows], and returns the column chosen for each mapped
/// role, or null when the user cancels. Without headers it only tells the user so.
Future<Map<CsvColumnRole, String>?> showCsvColumnMapperDialog({
  required BuildContext context,
  required List<String> headers,
  required List<List<String>> dataRows,
}) async {
  if (headers.isEmpty) {
    // Should not happen if CSV is valid and has headers
    await adaptiveScreenSizeDialog(
      context: context,
      title: AppL10n.tr(AppTranslationKeys.error),
      captionForClose: AppL10n.tr(AppTranslationKeys.confirm),
      isCompact: true,
      child: Text(AppL10n.tr(AppTranslationKeys.csvHeadersAreMissingOrEmpty)),
    );
    return null;
  }

  final Map<CsvColumnRole, String?> selected = autoDetectCsvColumns(headers, dataRows);
  Map<CsvColumnRole, String>? mapping;
  await adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.chooseColumns),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.confirm),
        isPrimary: true,
        onPressed: () {
          if (CsvColumnRole.values.any((CsvColumnRole role) => role.isRequired && selected[role] == null)) {
            SnackBarService.displayWarning(
              message: AppL10n.tr(AppTranslationKeys.pleaseMapAllFieldsDateDescriptionAmount),
            );
            return;
          }
          mapping = <CsvColumnRole, String>{
            for (final CsvColumnRole role in CsvColumnRole.values) role: ?selected[role],
          };
          Navigator.pop(context);
        },
      ),
    ],
    child: CsvColumnMapperDialog(headers: headers, dataRows: dataRows, selected: selected),
  );
  return mapping;
}
