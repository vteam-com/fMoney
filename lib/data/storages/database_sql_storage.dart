import 'dart:io';
import 'dart:typed_data';

import 'package:money/data/models/database_interface.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:sqlite3/sqlite3.dart';

/// local client SQLite access
class MyDatabaseImplementation implements DatabaseInterface {
  late final Database _db;

  /// Whether [load] opened [_db]; when opening failed there is nothing to close.
  bool _isOpen = false;

  /// Closes the database connection, if one was opened.
  @override
  void dispose() {
    if (!_isOpen) {
      return;
    }
    _isOpen = false;
    _db.close();
  }

  /// Executes SQL command on the database.
  @override
  void execute(String command) {
    _db.execute(command);
  }

  /// Initializes the database with required tables.
  void initDatabase(Database database) {
    database.execute(SharedSqlStrings.sqlSchemaBootstrap);
    // Add more tables or alter the schema as needed
  }

  /// SQL Delete
  @override
  void itemDelete(String tableName, String whereClause) {
    final String statement = SharedSqlStrings.sqlDeleteTemplate
        .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
        .replaceAll(SharedSqlStrings.sqlPlaceholderWhere, whereClause);
    _db.execute(statement);
  }

  /// Column names already present per table, so older files get missing columns added once.
  final Map<String, Set<String>> _knownColumns = <String, Set<String>>{};

  /// Adds any of [columnNames] missing from [tableName] (older files lack newer columns),
  /// so a save never fails with "no such column".
  void _ensureColumns(String tableName, Iterable<String> columnNames) {
    final Set<String> known = _knownColumns.putIfAbsent(
      tableName,
      () => _db
          .select(SharedSqlStrings.sqlTableInfoTemplate.replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName))
          .map((Row row) => row[SharedSqlStrings.columnName] as String)
          .toSet(),
    );
    for (final String columnName in columnNames) {
      if (known.add(columnName)) {
        _db.execute(
          SharedSqlStrings.sqlAddColumnTemplate
              .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
              .replaceAll(SharedSqlStrings.sqlPlaceholderColumns, columnName),
        );
      }
    }
  }

  /// SQL Insert
  @override
  void itemInsert(String tableName, MyJson data) {
    _ensureColumns(tableName, data.keys);
    final String columnNames = data.keys.map((String key) => '"$key"').join(', ');
    final String columnValues = data.values.map((dynamic value) => encodeValueWrapStringTypes(value)).join(', ');
    final String statement = SharedSqlStrings.sqlInsertTemplate
        .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
        .replaceAll(SharedSqlStrings.sqlPlaceholderColumns, columnNames)
        .replaceAll(SharedSqlStrings.sqlPlaceholderValues, columnValues);
    _db.execute(statement);
  }

  /// SQL Update
  @override
  void itemUpdate(
    String tableName,
    MyJson jsonMap,
    String whereClause,
  ) {
    _ensureColumns(tableName, jsonMap.keys);
    final List<String> setStatements = jsonMap.keys
        .map(
          (String key) => '"$key" = ${encodeValueWrapStringTypes(jsonMap[key])}',
        )
        .toList();

    final String fieldNamesAndValues = setStatements.join(', ');
    final String statement = SharedSqlStrings.sqlUpdateTemplate
        .replaceAll(SharedSqlStrings.sqlPlaceholderTable, tableName)
        .replaceAll(SharedSqlStrings.sqlPlaceholderSet, fieldNamesAndValues)
        .replaceAll(SharedSqlStrings.sqlPlaceholderWhere, whereClause);
    _db.execute(statement);
    if (_db.updatedRows == 0) {
      // the row is missing from the file: write it rather than silently dropping the change
      itemInsert(tableName, jsonMap);
    }
  }

  /// Loads database from file path.
  @override
  Future<void> load(String fileToOpen, Uint8List _ /* fileBytes */) async {
    if (File(fileToOpen).existsSync()) {
      _db = sqlite3.open(fileToOpen);
      _isOpen = true;
      // wait for another app (e.g. a sync client) to release the file instead of failing mid-save
      _db.execute(SharedSqlStrings.sqlBusyTimeout);
    } else {
      _db = sqlite3.open(fileToOpen);
      _isOpen = true;
      initDatabase(_db);
      // // commit to disk
      // _db.dispose();
      //
      // // open again
      // _db = sqlite3.open(fileToOpen);
    }
  }

  /// Executes SELECT query and returns results as list of MyJson.
  @override
  Future<List<MyJson>> select(String query) async {
    return _db.select(query);
  }

  /// Checks if table exists in the database.
  @override
  Future<bool> tableExists(String tableName) async {
    final ResultSet result = _db.select(
      SharedSqlStrings.sqlSelectTableNameByName,
      <Object?>[tableName],
    );
    return result.isNotEmpty;
  }
}
