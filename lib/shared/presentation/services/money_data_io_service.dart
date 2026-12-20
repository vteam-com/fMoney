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
import 'package:money/shared/domain/pending_changes_model.dart';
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

  /// Captures the pending changes of every table of [data], in save order; see [PendingChanges.markSaved].
  PendingChanges capturePendingChanges(Data data) =>
      PendingChanges.capture(_tables(data).map((_Table table) => table.collection));

  /// Saves the pending changes into the SQLite file at [filePath]; returns the changes written, else the error.
  ///
  /// The previous file is kept as `<file>.bak`, and all changes are written in one transaction:
  /// on any error nothing is written. Every change stays pending until the caller marks the result saved.
  /// The file is written on a background isolate, so the screen keeps painting while it is.
  Future<MoneyFileWritten> saveToSql(Data data, {required String filePath}) async {
    final PendingChanges changes = capturePendingChanges(data);
    return _withChanges(
      changes,
      await _writeSqlFile(filePath: filePath, tables: changes.sqlWrites, readBytesBack: false),
    );
  }

  /// Writes every live object into a brand-new SQLite file at [filePath] and returns its bytes (used by Save As).
  ///
  /// On the web the database is made in the page instead, and [filePath] is not used. Throws when an older file
  /// at [filePath] cannot be removed.
  /// Pending changes stay pending until the caller marks the result saved, once the file reached its destination.
  Future<MoneyFileWritten> writeAllToNewSqlFile(Data data, {required String filePath}) async {
    final PendingChanges changes = capturePendingChanges(data);
    final List<SqlTableWrites> tables = <SqlTableWrites>[
      for (final _Table table in _tables(data)) (tableName: table.tableName, rows: table.collection.allSqlWrites()),
    ];
    if (!kIsWeb) {
      final File file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    return _withChanges(changes, await _writeSqlFile(filePath: filePath, tables: tables, readBytesBack: true));
  }

  /// Returns [written], naming [changes] as what it wrote when it succeeded.
  MoneyFileWritten _withChanges(PendingChanges changes, MoneyFileWritten written) =>
      (changes: written.error == null ? changes : null, bytes: written.bytes, error: written.error);

  /// Writes [tables] into the SQLite file at [filePath] on a background isolate (inline on the web, which has
  /// none); returns the file's bytes when [readBytesBack], and the error message when the write failed.
  Future<MoneyFileWritten> _writeSqlFile({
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

  /// Writes all the data as a CSV-ZIP archive at [filePath], replacing the file there; returns the pending changes
  /// it holds, else the error.
  ///
  /// The previous file is kept as `<file>.bak`, and the archive is written to a temporary file first,
  /// then moved over [filePath]: on any error the original file is untouched.
  /// The tables are turned into CSV text here, then zipped and written on a background isolate, so the screen keeps
  /// painting meanwhile. Every change stays pending until the caller marks the result saved.
  Future<MoneyFileWritten> saveToZippedCsvFile(Data data, {required String filePath}) async {
    final PendingChanges changes = capturePendingChanges(data);
    final String? error = await _writeZippedCsvFileInBackground(filePath, _csvFiles(data));
    return (changes: error == null ? changes : null, bytes: null, error: error);
  }

  /// Returns all the data as the bytes of a CSV-ZIP archive, with the pending changes it holds.
  ///
  /// The archive is zipped on a background isolate (inline on the web, which has none).
  Future<MoneyFileWritten> csvZipBytes(Data data) async {
    final PendingChanges changes = capturePendingChanges(data);
    return (changes: changes, bytes: await compute(_zipCsvFiles, _csvFiles(data)), error: null);
  }

  /// Returns every table of [data] as the CSV file the archive holds for it.
  List<_CsvFile> _csvFiles(Data data) => <_CsvFile>[
    for (final _Table table in _tables(data)) (name: table.csvFileName, text: table.collection.toCSV()),
  ];
}

/// One file of a CSV-ZIP archive: its [name] and its CSV [text].
typedef _CsvFile = ({String name, String text});

/// Returns [files] zipped into one archive.
Uint8List _zipCsvFiles(List<_CsvFile> files) {
  final Archive archive = Archive();
  for (final _CsvFile file in files) {
    final List<int> bytes = utf8.encode(file.text);
    archive.addFile(ArchiveFile(file.name, bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Runs [_writeZippedCsvFile] on a background isolate (inline on the web); top level, so that only [filePath] and
/// [files] are sent to it.
Future<String?> _writeZippedCsvFileInBackground(String filePath, List<_CsvFile> files) =>
    compute((List<_CsvFile> csvFiles) => _writeZippedCsvFile(filePath, csvFiles), files);

/// Writes [files] zipped at [filePath] through a temporary file, keeping the previous file as `<file>.bak`;
/// returns null on success, else the error message. Runs on a background isolate, so it reads nothing but its
/// arguments.
Future<String?> _writeZippedCsvFile(String filePath, List<_CsvFile> files) async {
  final File temporaryFile = File('$filePath${MoneyDataIO._temporaryFileSuffix}');
  try {
    await temporaryFile.writeAsBytes(_zipCsvFiles(files), flush: true);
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
Future<MoneyFileWritten> _writeTablesToSqlFile({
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
    return (changes: null, bytes: null, error: e.toString());
  } finally {
    db.dispose();
  }
  return (changes: null, bytes: bytes, error: null);
}

/// Copies [filePath] to `<file>.bak` (replacing an older backup) before it gets overwritten.
void _keepBackupOf(String filePath) {
  final File file = File(filePath);
  if (file.existsSync()) {
    file.copySync('$filePath${MoneyDataIO._backupFileSuffix}');
  }
}
