// Imports
import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/database_interface.dart';
import 'package:money/data/models/sql_row_write_model.dart';
import 'package:money/data/storages/database_storage.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/screen_paint_helper.dart'
    if (dart.library.html) 'package:money/helpers/screen_paint_web_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:path/path.dart' as p;

/// Reads and writes all the money data as a SQLite database or a CSV-ZIP archive; see [MoneyFileFormat] for
/// picking one by file.
class MoneyDataIO {
  /// Creates the reader and writer; [openDatabase] makes the database the SQLite files are read and written with.
  MoneyDataIO({DatabaseInterface Function()? openDatabase}) : _openDatabase = openDatabase ?? MyDatabase.new;

  /// Makes the database a SQLite file is read or written with.
  final DatabaseInterface Function() _openDatabase;

  /// Suffix of the copy kept of a file before it is overwritten.
  static const String _backupFileSuffix = '.bak';

  /// Suffix of the file a CSV-ZIP save writes before moving it over the real file.
  static const String _temporaryFileSuffix = '.tmp';

  /// Loads data from SQLite database file.
  Future<bool> loadFromSql(
    Data data, {
    required String filePath,
    required Uint8List fileBytes,
  }) async {
    // Load from SQLite
    final String? pathToDatabaseFile = await validateDataBasePathIsValidAndExist(filePath, fileBytes);

    if (pathToDatabaseFile != null || fileBytes.isNotEmpty) {
      // Open or create the database
      final DatabaseInterface db = _openDatabase();

      try {
        await db.load(filePath, fileBytes);
        // Tables in dependency order (splits after transactions); a table missing from an older file loads empty
        for (final _Table table in _tables(data)) {
          // a spinner keeps turning on the web, where each table is read synchronously
          await letTheScreenPaintWhenDue();
          if (await db.tableExists(table.tableName)) {
            table.collection.loadFromJson(await _selectAll(db, table.tableName));
          }
        }
      } finally {
        // Close the database when done
        db.dispose();
      }
      return true;
    }
    return false;
  }

  /// Validates database file path and returns valid path or null.
  Future<String?> validateDataBasePathIsValidAndExist(
    String? filePath,
    Uint8List fileBytes,
  ) async {
    if (filePath == null || fileBytes.isNotEmpty) {
      return filePath;
    }
    // The web has no file system: there, a file opens only from its bytes
    return !kIsWeb && File(filePath).existsSync() ? filePath : null;
  }

  /// Saves the pending changes into the SQLite file at [filePath]; returns null on success, else the error message.
  ///
  /// The previous file is kept as `<file>.bak`, and all changes are written in one transaction:
  /// on any error nothing is written and every pending change stays pending.
  /// The file is written on a background isolate, so the screen keeps painting while it is.
  Future<String?> saveToSql(Data data, {required String filePath}) async {
    final MoneyFileBytes written = await _writeSqlFile(
      filePath: filePath,
      tables: _sqlWrites(data, (MoneyObjects<DataObject> collection) => collection.pendingSqlWrites()),
      readBytesBack: false,
    );
    if (written.error == null) {
      markAllSaved(data);
    }
    return written.error;
  }

  /// Writes every live object into a brand-new SQLite file at [filePath] and returns its bytes (used by Save As).
  ///
  /// On the web the database is made in the page instead, and [filePath] is not used.
  /// Pending changes stay pending: call [markAllSaved] once the file reached its destination.
  Future<MoneyFileBytes> writeAllToNewSqlFile(Data data, {required String filePath}) async {
    if (!kIsWeb) {
      final File file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    return _writeSqlFile(
      filePath: filePath,
      tables: _sqlWrites(data, (MoneyObjects<DataObject> collection) => collection.allSqlWrites()),
      readBytesBack: true,
    );
  }

  /// Marks every collection as matching the saved file (see [MoneyObjects.onSaveCommitted]).
  void markAllSaved(Data data) {
    for (final _Table table in _tables(data)) {
      table.collection.onSaveCommitted();
    }
  }

  /// Returns, for every table of [data] in save order, the rows [rowsOf] its collection gives.
  List<SqlTableWrites> _sqlWrites(Data data, List<SqlRowWrite> Function(MoneyObjects<DataObject>) rowsOf) {
    return <SqlTableWrites>[
      for (final _Table table in _tables(data)) (tableName: table.tableName, rows: rowsOf(table.collection)),
    ];
  }

  /// Writes [tables] into the SQLite file at [filePath] on a background isolate (inline on the web, which has
  /// none); returns the file's bytes when [readBytesBack], and the error message when the write failed.
  Future<MoneyFileBytes> _writeSqlFile({
    required String filePath,
    required List<SqlTableWrites> tables,
    required bool readBytesBack,
  }) {
    final DatabaseInterface Function() openDatabase = _openDatabase;
    return compute(
      (List<SqlTableWrites> rows) => _writeTablesToSqlFile(
        openDatabase: openDatabase,
        filePath: filePath,
        tables: rows,
        readBytesBack: readBytesBack,
      ),
      tables,
    );
  }

  // --- CSV Extension Methods ---

  /// Loads data from zipped CSV archive file.
  ///
  /// Every entry's checksum is verified: a damaged archive fails to load instead of
  /// opening with an empty table (the zip decoder otherwise returns no content for it).
  Future<void> loadFromZippedCsv(
    Data data,
    String filePathToLoad,
    Uint8List fileBytes,
  ) async {
    final List<int> bytes = fileBytes.isNotEmpty ? fileBytes : await File(filePathToLoad).readAsBytes();
    await loadFromArchive(data, ZipDecoder().decodeBytes(bytes, verify: true));
  }

  /// Loads data from archive containing multiple CSV files.
  ///
  /// Files are loaded in [_tables] order (not archive order) so that splits
  /// are attached to transactions that are already loaded.
  /// Lets the screen paint between files (see [letTheScreenPaintWhenDue]).
  Future<void> loadFromArchive(Data data, Archive archive) async {
    final Map<String, String> contentByFileName = <String, String>{};
    for (final ArchiveFile file in archive) {
      if (file.isFile) {
        contentByFileName[p.basename(file.name).toLowerCase()] = getZipSingleFileContent(file);
      }
    }

    for (final _Table table in _tables(data)) {
      await letTheScreenPaintWhenDue();
      final String? fileContent = contentByFileName[table.csvFileName];
      if (fileContent != null) {
        table.collection.loadFromJson(convertFromRawCsvTextToListOfJSonObject(fileContent));
      }
    }
  }

  /// Extracts and returns content from a single zip archive file.
  ///
  /// Throws when the entry cannot be read: an unreadable table must fail the load,
  /// not open as an empty table that the next save would write over the real one.
  String getZipSingleFileContent(ArchiveFile file) {
    final List<int> fileBytes = file.content as List<int>;
    return utf8.decode(fileBytes, allowMalformed: true);
  }

  /// Writes all the data as a CSV-ZIP archive at [filePath], replacing the file there.
  ///
  /// The previous file is kept as `<file>.bak`, and the archive is written to a temporary file first,
  /// then moved over [filePath]: on any error the original file is untouched.
  /// Pending changes stay pending: call [markAllSaved] once this succeeded.
  /// Returns null on success, else the error message.
  Future<String?> saveToZippedCsvFile(Data data, {required String filePath}) async {
    final File temporaryFile = File('$filePath$_temporaryFileSuffix');
    try {
      await temporaryFile.writeAsBytes(getCsvZipAchieveListOfInt(data), flush: true);
      _keepBackupOf(filePath);
      await temporaryFile.rename(filePath);
      return null;
    } catch (e) {
      if (temporaryFile.existsSync()) {
        temporaryFile.deleteSync();
      }
      return e.toString();
    }
  }

  /// Creates and returns CSV zip archive as list of integers.
  List<int> getCsvZipAchieveListOfInt(Data data) {
    // Create the ZIP archive
    final Archive archive = Archive();

    // One CSV file per table
    for (final _Table table in _tables(data)) {
      final List<int> bytes = utf8.encode(table.collection.toCSV());
      archive.addFile(ArchiveFile(table.csvFileName, bytes.length, bytes));
    }
    // Encode the archive to a byte array
    return ZipEncoder().encode(archive);
  }
}

/// One persisted table: its SQL name, its file name in the CSV archive, and its collection.
typedef _Table = ({String tableName, String csvFileName, MoneyObjects<DataObject> collection});

/// Matches the capital letters that start the second and later words of a table name.
final RegExp _wordStart = RegExp(r'(?<!^)[A-Z]');

/// Returns the table of [collection]; its CSV file is the table name in snake case, e.g. rent_units.csv.
_Table _table(MoneyObjects<DataObject> collection) => (
  tableName: collection.tableName,
  csvFileName:
      '${collection.tableName.replaceAllMapped(_wordStart, (Match m) => '_${m[0]}').toLowerCase()}.${SharedStrings.fileExtensionCsv}',
  collection: collection,
);

/// Returns every persisted table in load/save order, shared by SQL and CSV: all of [Data.tables], so none goes unsaved.
///
/// Tables come in name order, which loads accounts before the transactions that look up their account,
/// then the splits, which attach to transactions already loaded.
List<_Table> _tables(Data data) {
  final List<MoneyObjects<DataObject>> collections =
      data.tables.where((MoneyObjects<DataObject> collection) => collection != data.splits).toList()
        ..sort((MoneyObjects<DataObject> a, MoneyObjects<DataObject> b) => a.tableName.compareTo(b.tableName))
        ..add(data.splits);
  return collections.map(_table).toList();
}

/// Returns every row of the table [tableName] of [db].
Future<List<Map<String, dynamic>>> _selectAll(DatabaseInterface db, String tableName) async {
  return await db.select('${SharedSqlStrings.sqlSelectAllPrefix}$tableName');
}

/// Writes [tables] into the SQLite file at [filePath], made with [openDatabase], in one transaction; returns the
/// file's bytes when [readBytesBack], and the error message when the write failed.
///
/// A file that already exists is first copied to `<file>.bak`. Runs on a background isolate, so it reads nothing
/// but its arguments.
Future<MoneyFileBytes> _writeTablesToSqlFile({
  required DatabaseInterface Function() openDatabase,
  required String filePath,
  required List<SqlTableWrites> tables,
  required bool readBytesBack,
}) async {
  // the web has no file system: its database is always a new one in the page
  final bool isExistingFile = !kIsWeb && File(filePath).existsSync();
  final DatabaseInterface db = openDatabase();
  Uint8List? bytes;
  try {
    await db.load(filePath, Uint8List(0));
    if (isExistingFile) {
      _keepBackupOf(filePath);
    }
    db.execute(SharedSqlStrings.sqlBeginTransaction);
    try {
      if (!await db.tableExists(SharedStrings.tableEvents)) {
        // Create the Events table if it doesn't exist
        db.execute(SharedSqlStrings.sqlCreateEventsTable);
      }
      for (final SqlTableWrites table in tables) {
        for (final SqlRowWrite row in table.rows) {
          row.applyTo(db, table.tableName);
        }
      }
      db.execute(SharedSqlStrings.sqlCommitTransaction);
    } catch (_) {
      db.execute(SharedSqlStrings.sqlRollbackTransaction);
      rethrow;
    }
    if (readBytesBack) {
      bytes = db.toBytes();
    }
  } catch (e) {
    return (bytes: null, error: e.toString());
  } finally {
    db.dispose();
  }
  return (bytes: bytes, error: null);
}

/// Copies [filePath] to `<file>.bak` (replacing an older backup) before it gets overwritten.
void _keepBackupOf(String filePath) {
  final File file = File(filePath);
  if (file.existsSync()) {
    file.copySync('$filePath${MoneyDataIO._backupFileSuffix}');
  }
}
