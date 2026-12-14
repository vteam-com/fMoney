import 'dart:typed_data';

import 'package:money/helpers/json_helper.dart';

/// Abstract interface for database operations (load, select, execute, insert, update, delete), implemented on
/// native and web.
///
/// A read-only database (the web one) throws [UnsupportedError] from the operations that write: [execute],
/// [itemInsert], [itemUpdate] and [itemDelete].
abstract class DatabaseInterface {
  /// Opens the database file at [filePath], creating it when missing, or the copy of it in [fileBytes] where files
  /// cannot be opened (web).
  Future<void> load(String filePath, Uint8List fileBytes);

  /// Returns the rows [query] selects.
  Future<List<MyJson>> select(String query);

  /// True when the table [tableName] exists.
  Future<bool> tableExists(String tableName);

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
