import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// Inserts, updates and deletes rows with SQL statements built from JSON, first adding the columns a table lacks
/// (older files lack newer columns), so a save never fails with "no such column".
///
/// Shared by the native and the web databases, which supply [execute], [selectRows] and [changedRowCount].
mixin SqlRowWriter {
  /// Column names already present per table, so missing columns are added once.
  final Map<String, Set<String>> _knownColumns = <String, Set<String>>{};

  /// Executes the SQL [command].
  void execute(String command);

  /// Returns the rows [query] selects, right away.
  List<MyJson> selectRows(String query);

  /// How many rows the last statement inserted, updated or deleted.
  int get changedRowCount;

  /// SQL Delete
  void itemDelete(String tableName, String whereClause) {
    execute(
      SharedSqlStrings.sqlDeleteTemplate
          .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
          .replaceAll(SharedSqlStrings.sqlPlaceholderWhere, whereClause),
    );
  }

  /// SQL Insert
  void itemInsert(String tableName, MyJson data) {
    _ensureColumns(tableName, data.keys);
    final String columnNames = data.keys.map((String key) => '"$key"').join(', ');
    final String columnValues = data.values.map((dynamic value) => encodeValueWrapStringTypes(value)).join(', ');
    execute(
      SharedSqlStrings.sqlInsertTemplate
          .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
          .replaceAll(SharedSqlStrings.sqlPlaceholderColumns, columnNames)
          .replaceAll(SharedSqlStrings.sqlPlaceholderValues, columnValues),
    );
  }

  /// SQL Update; a row missing from the file is inserted rather than the change silently dropped.
  void itemUpdate(String tableName, MyJson jsonMap, String whereClause) {
    _ensureColumns(tableName, jsonMap.keys);
    final String fieldNamesAndValues = jsonMap.keys
        .map((String key) => '"$key" = ${encodeValueWrapStringTypes(jsonMap[key])}')
        .join(', ');
    execute(
      SharedSqlStrings.sqlUpdateTemplate
          .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
          .replaceAll(SharedSqlStrings.sqlPlaceholderSet, fieldNamesAndValues)
          .replaceAll(SharedSqlStrings.sqlPlaceholderWhere, whereClause),
    );
    if (changedRowCount == 0) {
      itemInsert(tableName, jsonMap);
    }
  }

  /// Adds any of [columnNames] missing from [tableName].
  void _ensureColumns(String tableName, Iterable<String> columnNames) {
    final Set<String> known = _knownColumns.putIfAbsent(
      tableName,
      () =>
          selectRows(SharedSqlStrings.sqlTableInfoTemplate.replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName))
              .map((MyJson row) => row[SharedSqlStrings.columnName] as String)
              .toSet(),
    );
    for (final String columnName in columnNames) {
      if (known.add(columnName)) {
        execute(
          SharedSqlStrings.sqlAddColumnTemplate
              .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
              .replaceAll(SharedSqlStrings.sqlPlaceholderColumns, columnName),
        );
      }
    }
  }
}
