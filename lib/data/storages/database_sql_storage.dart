import 'dart:io';
import 'dart:typed_data';

import 'package:money/data/models/database_interface.dart';
import 'package:money/data/storages/sql_row_writer_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:sqlite3/sqlite3.dart';

/// local client SQLite access
class MyDatabaseImplementation with SqlRowWriter implements DatabaseInterface {
  late final Database _db;

  /// The file [load] opened.
  late final String _filePath;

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

  /// Rows the last statement inserted, updated or deleted.
  @override
  int get changedRowCount => _db.updatedRows;

  /// Executes the SELECT [query] and returns its rows.
  @override
  List<MyJson> selectRows(String query) => _db.select(query);

  /// Reads the database file: call it once the writes are committed.
  @override
  Uint8List toBytes() => File(_filePath).readAsBytesSync();

  /// Loads database from file path.
  @override
  Future<void> load(String fileToOpen, Uint8List _ /* fileBytes */) async {
    _filePath = fileToOpen;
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
  Future<List<MyJson>> select(String query) async => selectRows(query);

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
