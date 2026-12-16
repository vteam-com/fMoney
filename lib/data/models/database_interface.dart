import 'dart:typed_data';

import 'package:money/helpers/json_helper.dart';

/// Abstract interface for database operations (load, select, execute, insert, update, delete, export), implemented
/// on native and web.
abstract class DatabaseInterface {
  /// Opens the database file at [filePath], creating it when missing, or the copy of it in [fileBytes] where files
  /// cannot be opened (web), where empty [fileBytes] make a new database.
  Future<void> load(String filePath, Uint8List fileBytes);

  /// Returns the rows [query] selects.
  Future<List<MyJson>> select(String query);

  /// True when the table [tableName] exists.
  Future<bool> tableExists(String tableName);

  /// Returns the whole database as the content of a .mmdb file; call it once the writes are committed.
  Uint8List toBytes();

  /// Closes the database.
  void dispose();

  /// Executes the SQL [command], such as a transaction statement or a table creation.
  void execute(String command);

  /// Inserts an item into the specified table.
  void itemInsert(String tableName, MyJson data);

  /// Updates an item in the specified table matching the [whereClause].
  void itemUpdate(
    String tableName,
    MyJson jsonMap,
    String whereClause,
  );

  /// Deletes items from the specified table matching the [whereClause].
  void itemDelete(String tableName, String whereClause);
}
