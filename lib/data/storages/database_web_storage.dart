// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:money/data/models/database_interface.dart';
import 'package:money/data/storages/sql_row_writer_helper.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// Web database implementation over SQL.js (see the functions `web/index.html` defines): the database lives in the
/// page, read from the bytes of an opened file, or new and empty for Save As, which exports it with [toBytes].
class MyDatabaseImplementation with SqlRowWriter implements DatabaseInterface {
  /// Nothing to close: the database lives in the page.
  @override
  void dispose() {}

  /// Rows the last statement inserted, updated or deleted.
  @override
  int get changedRowCount => globalContext.callMethod<JSNumber>('changedRowCount'.toJS).toDartInt;

  /// Executes the SQL [command]; throws when SQL.js reports an error.
  @override
  void execute(String command) => _runSql(command);

  /// Loads the database from [fileBytes], or makes a new one with every table when there are none.
  @override
  Future<void> load(String fileToOpen, Uint8List fileBytes) async {
    try {
      globalContext.callMethod<JSAny?>(
        'loadDatabaseFromBinary'.toJS,
        fileBytes.isEmpty ? null : fileBytes.toJS,
      );
      if (fileBytes.isEmpty) {
        // a new database, like a new native file
        execute(SharedSqlStrings.sqlSchemaBootstrap);
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        module: 'database_web_storage',
        operation: 'load',
        error: e,
        stackTrace: stackTrace,
        context: <String, Object?>{
          'fileToOpen': fileToOpen,
          'bytesCount': fileBytes.length,
        },
      );
      rethrow;
    }
  }

  /// Executes SQL query and returns results as list of maps in web environment.
  @override
  Future<List<MyJson>> select(String query) async {
    try {
      return selectRows(query);
    } catch (e, stackTrace) {
      AppLogger.error(
        module: 'database_web_storage',
        operation: 'select',
        error: e,
        stackTrace: stackTrace,
        context: <String, Object?>{'query': query},
      );
      // a failed read must not look like an empty table
      rethrow;
    }
  }

  /// Executes the SELECT [query] and returns the rows of its first result set.
  @override
  List<MyJson> selectRows(String query) {
    final Object? dartResult = _runSql(query);
    if (dartResult is! List<dynamic> || dartResult.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    // Access the first result set, ensuring it's a map-like object.
    final dynamic firstResult = dartResult.first;
    if (firstResult is! Map<dynamic, dynamic>) {
      AppLogger.warning(
        module: 'database_web_storage',
        operation: 'select',
        message: 'Unexpected result set structure.',
        context: <String, Object?>{'query': query},
      );
      return <Map<String, dynamic>>[];
    }
    // Convert the first result map to List<Map<String, dynamic>>.
    return _convertJsResultToList(
      firstResult.map(
        (dynamic key, dynamic value) => MapEntry<String, dynamic>(key.toString(), value),
      ),
    );
  }

  /// Check if a table exists in the database
  @override
  Future<bool> tableExists(String tableName) async {
    try {
      final List<Map<String, dynamic>> list = await select(
        SharedSqlStrings.sqlSelectTableNames,
      );
      return _listMapContains(list, SharedSqlStrings.columnName, tableName);
    } catch (e, stackTrace) {
      AppLogger.error(
        module: 'database_web_storage',
        operation: 'tableExists',
        error: e,
        stackTrace: stackTrace,
        context: <String, Object?>{'tableName': tableName},
      );
      rethrow;
    }
  }

  /// Exports the database as the bytes of a SQLite file.
  @override
  Uint8List toBytes() => globalContext.callMethod<JSUint8Array>('exportDatabase'.toJS).toDart;

  /// Runs [sql] with SQL.js and returns its result sets; throws when SQL.js reports an error.
  Object? _runSql(String sql) {
    final Object? result = globalContext.callMethod<JSAny?>('executeSql'.toJS, sql.toJS).dartify();
    if (result is String) {
      // the JS bridge reports failures as an "Error: ..." string
      throw StateError(result);
    }
    return result;
  }

  /// Converts SQL.js result map to a typed list of row maps.
  List<Map<String, dynamic>> _convertJsResultToList(
    Map<String, dynamic> jsResult,
  ) {
    final List<String> columns = List<String>.from(
      jsResult['columns'] as List<dynamic>,
    );
    final List<dynamic> values = jsResult['values'] as List<dynamic>;
    if (values.isEmpty) {
      return <Map<String, dynamic>>[];
    }
    // Map each row's values to its column name
    return values.map((dynamic row) {
      final List<dynamic> rowValues = row as List<dynamic>;
      return Map<String, dynamic>.fromIterables(columns, rowValues);
    }).toList();
  }

  bool _listMapContains(
    List<Map<String, dynamic>> list,
    String field,
    String value,
  ) {
    return list.any((Map<String, dynamic> map) => map[field] == value);
  }
}
