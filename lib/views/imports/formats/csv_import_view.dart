// ignore_for_file: always_put_control_body_on_new_line

import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/csv_parser_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/import_file_reader_helper.dart';
import 'package:money/views/imports/shared/import_row_helper.dart';
import 'package:money/widgets/dialogs/csv_column_mapper_dialog.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const String _actionDescriptionSeparator = ' | ';
const int _nearbyActionPrimaryOffset = 2;
const int _nearbyActionSecondaryOffset = 1;
const List<String> _fallbackActionHeaderAliases = <String>[
  'action',
  'activity',
  'details',
  'transaction',
  'transaction details',
  'narrative',
  'memo',
];

/// Imports CSV file and parses transaction data from comma-separated format into [data].
Future<void> importCSV(BuildContext context, String filePath, Data data) async {
  try {
    final String? csvContent = await readNonEmptyImportText(context, filePath);
    if (csvContent == null || !context.mounted) return;

    final CsvRowsData csvRowsData = parseCsvContent(csvContent);
    await mapColumnsAndPresent(
      context,
      headers: csvRowsData.headers,
      dataRows: csvRowsData.dataRows,
      data: data,
      load: (Map<CsvColumnRole, String> columnMapping) =>
          loadCSV(csvRowsData.headers, csvRowsData.dataRows, columnMapping),
      emptyMessage: AppL10n.tr(AppTranslationKeys.noValidEntriesFoundInCsvToImport),
      cancelledMessage: AppL10n.tr(AppTranslationKeys.csvImportCancelled),
    );
  } catch (e) {
    SnackBarService.displayError(
      message: AppL10n.tr(AppTranslationKeys.errorImportingCsvError, params: <String, String>{'error': e.toString()}),
    );
  }
}

/// Returns a case-insensitive header index or -1 if the header is absent.
int _indexOfHeaderIgnoreCase(List<String> headers, String targetHeader) {
  for (int i = 0; i < headers.length; i++) {
    if (headers[i].trim().toLowerCase() == targetHeader.toLowerCase()) {
      return i;
    }
  }
  return -1;
}

/// Returns the first matching index among common action-like header aliases.
int _findActionHeaderIndex(List<String> headers) {
  for (final String alias in _fallbackActionHeaderAliases) {
    final int index = _indexOfHeaderIgnoreCase(headers, alias);
    if (index >= 0) {
      return index;
    }
  }
  return -1;
}

/// Returns true when [candidate] can be used as an Action fallback for [descriptionValue].
bool _isValidActionCandidate(String candidate, String descriptionValue) {
  if (isDescriptionPlaceholder(candidate)) {
    return false;
  }
  return normalizeForPlaceholderCheck(candidate) != normalizeForPlaceholderCheck(descriptionValue);
}

/// Returns true when [headerValue] semantically represents action/details text.
bool _isActionLikeHeader(String headerValue) {
  final String normalizedHeader = normalizeForPlaceholderCheck(headerValue);
  for (final String headerAlias in _fallbackActionHeaderAliases) {
    final String normalizedAlias = normalizeForPlaceholderCheck(headerAlias);
    if (normalizedHeader.contains(normalizedAlias)) {
      return true;
    }
  }
  return false;
}

/// Resolves Action text from known headers or nearby columns for placeholder descriptions.
String _resolveActionValue({
  required List<String> headers,
  required List<String> row,
  required int actionIndex,
  required int descriptionIndex,
  required String descriptionValue,
}) {
  final bool placeholderDescription = isDescriptionPlaceholder(descriptionValue);

  if (actionIndex >= 0 && actionIndex < row.length) {
    final String actionFromHeader = row[actionIndex].trim();
    if (_isValidActionCandidate(actionFromHeader, descriptionValue)) {
      return actionFromHeader;
    }
  }

  // Only use positional heuristics when description is clearly a placeholder.
  if (!placeholderDescription) {
    return '';
  }

  final List<int> nearbyCandidateIndices = <int>[
    descriptionIndex - _nearbyActionPrimaryOffset,
    descriptionIndex - _nearbyActionSecondaryOffset,
  ];
  for (final int index in nearbyCandidateIndices) {
    if (index < 0 || index >= row.length) {
      continue;
    }
    if (index >= headers.length || !_isActionLikeHeader(headers[index])) {
      continue;
    }
    final String candidate = row[index].trim();
    if (_isValidActionCandidate(candidate, descriptionValue)) {
      return candidate;
    }
  }

  for (int i = 0; i < headers.length && i < row.length; i++) {
    if (!_isActionLikeHeader(headers[i])) {
      continue;
    }

    final String candidate = row[i].trim();
    if (_isValidActionCandidate(candidate, descriptionValue)) {
      return candidate;
    }
  }

  return '';
}

/// Builds the final import description from [descriptionValue] and [actionValue].
///
/// Rules:
/// - If [descriptionValue] is empty/placeholder, use [actionValue].
/// - If [actionValue] is empty, use [descriptionValue].
/// - If [actionValue] already contains [descriptionValue], use [actionValue].
/// - Otherwise combine both values for better traceability.
String _resolveDescription(String descriptionValue, String actionValue) {
  final String trimmedAction = actionValue.trim();
  final String trimmedDescription = descriptionValue.trim();

  if (isDescriptionPlaceholder(trimmedDescription)) {
    return trimmedAction;
  }

  if (trimmedAction.isEmpty) {
    return trimmedDescription;
  }

  final String actionLower = trimmedAction.toLowerCase();
  final String descriptionLower = trimmedDescription.toLowerCase();
  if (actionLower.contains(descriptionLower)) {
    return trimmedAction;
  }

  return '$trimmedAction$_actionDescriptionSeparator$trimmedDescription';
}

/// Loads CSV data from headers, rows, and column mapping into ImportData.
ImportData loadCSV(
  List<String> headers,
  List<List<String>> dataRows,
  Map<CsvColumnRole, String> columnMapping,
) {
  final ImportData importData = ImportData();
  importData.fileType = SharedStrings.fileTypeCsv;
  importData.diagnostics.processedRows = dataRows.length;

  final String? dateColumnName = columnMapping[CsvColumnRole.date];
  final String? descriptionColumnName = columnMapping[CsvColumnRole.description];
  final String? amountColumnName = columnMapping[CsvColumnRole.amount];
  if (dateColumnName == null || descriptionColumnName == null || amountColumnName == null) {
    importData.diagnostics.incrementSkipped(importSkipReasonMissingRequiredMapping);
    return importData;
  }

  final int dateIndex = indexOfMappedColumn(headers, dateColumnName);
  final int descriptionIndex = indexOfMappedColumn(headers, descriptionColumnName);
  final int amountIndex = indexOfMappedColumn(headers, amountColumnName);
  final int actionIndex = _findActionHeaderIndex(headers);

  if (dateIndex == -1 || descriptionIndex == -1 || amountIndex == -1) {
    importData.diagnostics.incrementSkipped(importSkipReasonMissingMappedColumns);
    return importData;
  }

  // Optional fields for investment/stock transactions
  final String? quantityColumnName = columnMapping[CsvColumnRole.quantity];
  final String? priceColumnName = columnMapping[CsvColumnRole.price];
  final int quantityIndex = quantityColumnName != null ? indexOfMappedColumn(headers, quantityColumnName) : -1;
  final int priceIndex = priceColumnName != null ? indexOfMappedColumn(headers, priceColumnName) : -1;
  final DateFieldOrder dateOrder = dateFieldOrderForLocale();

  for (int i = 0; i < dataRows.length; i++) {
    final List<String> row = dataRows[i];

    final List<int> requiredIndices = <int>[dateIndex, descriptionIndex, amountIndex];
    if (quantityIndex >= 0) {
      requiredIndices.add(quantityIndex);
    }
    if (priceIndex >= 0) {
      requiredIndices.add(priceIndex);
    }

    final int maxIndex = requiredIndices.reduce((int a, int b) => a > b ? a : b);
    if (row.length <= maxIndex) {
      importData.diagnostics.incrementSkipped(importSkipReasonInsufficientColumns);
      continue;
    }

    final DateTime? date = parseDateFlexible(row[dateIndex], order: dateOrder);
    if (date == null) {
      importData.diagnostics.incrementSkipped(importSkipReasonInvalidDate);
      continue;
    }

    final String actionValue = _resolveActionValue(
      headers: headers,
      row: row,
      actionIndex: actionIndex,
      descriptionIndex: descriptionIndex,
      descriptionValue: row[descriptionIndex],
    );
    final String description = _resolveDescription(row[descriptionIndex], actionValue);
    if (description.isEmpty) {
      importData.diagnostics.incrementSkipped(importSkipReasonEmptyDescription);
      continue;
    }

    final double? amount = parseAmountFlexible(row[amountIndex]);
    if (amount == null) {
      importData.diagnostics.incrementSkipped(importSkipReasonInvalidAmount);
      continue;
    }

    importData.entries.add(
      ImportEntry(
        date: date,
        name: description,
        amount: amount,
        type: SharedStrings.importTypeCsv,
        fitid: '${SharedStrings.fitidPrefixCsvRow}${i + 1}_${date.millisecondsSinceEpoch}',
        memo: actionValue,
        number: '',
        stockAction: '',
        stockSymbol: '',
        stockQuantity: optionalAmountAt(row, quantityIndex),
        stockPrice: optionalAmountAt(row, priceIndex),
        stockCommission: 0.0,
      ),
    );
  }
  return importData;
}
