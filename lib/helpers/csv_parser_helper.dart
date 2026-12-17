import 'package:csv/csv.dart';
import 'package:money/helpers/string_helper.dart';

/// Represents parsed CSV headers and data rows.
class CsvRowsData {
  /// Creates parsed CSV rows data.
  CsvRowsData({
    required this.headers,
    required this.dataRows,
  });

  /// Header columns from the first CSV row.
  final List<String> headers;

  /// Data rows from the remaining CSV rows.
  final List<List<String>> dataRows;
}

/// Splits [content] into rows of fields with RFC 4180 rules: quoted fields may hold separators, newlines
/// and doubled quotes; rows end at `\n`, `\r\n` or a lone `\r`; blank lines are skipped.
///
/// [separator] separates the fields; null detects it from the text. A leading UTF-8 BOM is dropped.
List<List<String>> parseCsvRows(String content, {String? separator}) {
  return CsvDecoder(fieldDelimiter: separator)
      .convert(removeUtf8Bom(content))
      .map((List<dynamic> row) => row.map((dynamic cell) => cell?.toString() ?? '').toList())
      .toList();
}

/// Parses CSV [csvContent], its separator detected, into headers and data rows with every cell trimmed.
CsvRowsData parseCsvContent(String csvContent) {
  final List<List<String>> rows = parseCsvRows(csvContent)
      .map((List<String> row) => row.map((String cell) => cell.trim()).toList())
      .toList();
  if (rows.isEmpty) {
    return CsvRowsData(headers: <String>[], dataRows: <List<String>>[]);
  }
  return CsvRowsData(headers: rows.first, dataRows: rows.skip(1).toList());
}
